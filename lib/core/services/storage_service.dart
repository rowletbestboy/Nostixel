import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart';

import '../models/app_settings.dart';
import '../models/game_cheat.dart';
import '../models/game_entry.dart';
import '../models/resume_state.dart';
import '../models/save_state.dart';
import 'cartridge_save_path.dart';
import 'emulator_player_storage.dart';
import 'game_cheat_repository.dart';
import 'game_library_repository.dart';
import 'rom_import_service.dart';
import 'resume_state_repository.dart';
import 'save_state_repository.dart';

class StorageService implements EmulatorPlayerStorage {
  StorageService._(Database database, this._prefs)
    : _saveStates = SaveStateRepository(database),
      _gameCheats = GameCheatRepository(database),
      _resumeStates = ResumeStateRepository(database),
      _library = GameLibraryRepository(database);

  static StorageService? _instance;

  final SharedPreferences _prefs;
  final SaveStateRepository _saveStates;
  final GameCheatRepository _gameCheats;
  final ResumeStateRepository _resumeStates;
  final GameLibraryRepository _library;

  static Future<StorageService> init() async {
    if (_instance != null) {
      return _instance!;
    }

    final prefs = await SharedPreferences.getInstance();
    final dir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(dir.path, 'nostixel.db');
    final db = sqlite3.open(dbPath);

    _instance = StorageService._(db, prefs);
    return _instance!;
  }

  Future<List<GameEntry>> loadGames() async {
    return _library.loadGames();
  }

  Future<void> addGame(GameEntry game) async {
    _library.addGame(game);
  }

  Future<GameEntry> registerImportedRom({
    required ImportedRomFile rom,
    required String displayName,
  }) async {
    final existing = _library.findByContentHash(rom.contentSha256);
    if (existing != null) return existing;

    final legacyPaths = _library
        .loadLegacyGames()
        .map((game) => game.romPath!)
        .toList(growable: false);
    final legacyPath = await findUniqueLegacyRomPath(
      legacyPaths: legacyPaths,
      contentHash: rom.contentSha256,
    );

    return _library.registerImportedRom(
      romPath: rom.romPath,
      contentHash: rom.contentSha256,
      displayName: displayName,
      legacyRomPath: legacyPath,
    );
  }

  @override
  Future<void> saveSettings(AppSettings settings) async {
    for (final entry in settings.toStorageValues().entries) {
      final saved = switch (entry.value) {
        bool value => await _prefs.setBool(entry.key, value),
        int value => await _prefs.setInt(entry.key, value),
        double value => await _prefs.setDouble(entry.key, value),
        String value => await _prefs.setString(entry.key, value),
        _ => throw StateError('Unsupported preference type for ${entry.key}.'),
      };
      if (!saved) {
        throw StateError('Unable to save preference "${entry.key}".');
      }
    }
  }

  AppSettings loadSettings() {
    final values = <String, Object?>{
      for (final key in _prefs.getKeys()) key: _prefs.get(key),
    };
    return AppSettings.fromStorageValues(values);
  }

  Future<void> saveSelectedRomPath(String romPath) async {
    await _prefs.setString('selectedRomPath', romPath);
  }

  Future<void> saveSelectedRomIdentity(String romIdentity) async {
    await _prefs.setString('selectedRomIdentity', romIdentity);
  }

  String? loadSelectedRomPath() {
    return _prefs.getString('selectedRomPath');
  }

  String? loadSelectedRomIdentity() {
    return _prefs.getString('selectedRomIdentity');
  }

  @override
  Future<String> cartridgeSaveFilePathForIdentity(String romIdentity) async {
    final appSupportDirectory = await getApplicationSupportDirectory();
    final saveDirectory = p.join(appSupportDirectory.path, 'cartridge_saves');
    return ensureCartridgeSavePath(
      saveDirectory: saveDirectory,
      romIdentity: romIdentity,
    );
  }

  Future<void> clearSelectedRomPath() async {
    await _prefs.remove('selectedRomPath');
  }

  @override
  Future<List<SaveState>> loadSaveStates({String? romIdentity}) async {
    return _saveStates.loadSaveStates(romIdentity: romIdentity);
  }

  @override
  Future<SaveState?> loadSaveState({
    required String romIdentity,
    required int slot,
  }) {
    return _saveStates.loadSaveState(romIdentity: romIdentity, slot: slot);
  }

  @override
  Future<void> saveSaveState(SaveState saveState) {
    return _saveStates.saveSaveState(saveState);
  }

  Future<void> deleteSaveState({
    required String romIdentity,
    required int slot,
  }) {
    return _saveStates.deleteSaveState(romIdentity: romIdentity, slot: slot);
  }

  @override
  Future<List<GameCheat>> loadGameCheats(String romIdentity) {
    return _gameCheats.loadGameCheats(romIdentity);
  }

  @override
  Future<void> saveGameCheat(GameCheat cheat) {
    return _gameCheats.saveGameCheat(cheat);
  }

  @override
  Future<void> deleteGameCheat(String romIdentity, String id) {
    return _gameCheats.deleteGameCheat(romIdentity, id);
  }

  @override
  Future<ResumeState?> loadResumeState(String romIdentity) {
    return _resumeStates.loadResumeState(romIdentity);
  }

  @override
  Future<void> saveResumeState(ResumeState state) {
    return _resumeStates.saveResumeState(state);
  }

  Future<void> deleteResumeState(String romIdentity) {
    return _resumeStates.deleteResumeState(romIdentity);
  }
}

Future<String?> findUniqueLegacyRomPath({
  required List<String> legacyPaths,
  required String contentHash,
}) async {
  if (legacyPaths.isEmpty) return null;
  final targetHash = contentHash;
  final matchingPaths = await Isolate.run(() async {
    final matches = <String>[];
    for (final path in legacyPaths) {
      final file = File(path);
      if (!await file.exists()) continue;
      final digest = await sha256.bind(file.openRead()).first;
      if (digest.toString() == targetHash) {
        matches.add(path);
      }
    }
    return matches;
  });
  return matchingPaths.length == 1 ? matchingPaths.single : null;
}
