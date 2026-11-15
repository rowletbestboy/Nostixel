import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart';

import '../models/app_settings.dart';
import '../models/game_entry.dart';
import '../models/save_state.dart';
import 'cartridge_save_path.dart';
import 'game_library_repository.dart';
import 'rom_import_service.dart';
import 'save_state_repository.dart';

class StorageService {
  StorageService._(Database database, this._prefs)
    : _saveStates = SaveStateRepository(database),
      _library = GameLibraryRepository(database);

  static StorageService? _instance;

  final SharedPreferences _prefs;
  final SaveStateRepository _saveStates;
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

  Future<void> saveSettings(AppSettings settings) async {
    await _prefs.setBool('keepScreenAwake', settings.keepScreenAwake);
    await _prefs.setBool('enableVibration', settings.enableVibration);
    await _prefs.setBool('performanceProfile', settings.performanceProfile);
  }

  AppSettings loadSettings() {
    return AppSettings(
      keepScreenAwake: _prefs.getBool('keepScreenAwake') ?? true,
      enableVibration: _prefs.getBool('enableVibration') ?? true,
      performanceProfile: _prefs.getBool('performanceProfile') ?? false,
    );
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

  Future<List<SaveState>> loadSaveStates({String? romIdentity}) async {
    return _saveStates.loadSaveStates(romIdentity: romIdentity);
  }

  Future<SaveState?> loadSaveState({
    required String romIdentity,
    required int slot,
  }) {
    return _saveStates.loadSaveState(romIdentity: romIdentity, slot: slot);
  }

  Future<void> saveSaveState(SaveState saveState) {
    return _saveStates.saveSaveState(saveState);
  }

  Future<void> deleteSaveState({
    required String romIdentity,
    required int slot,
  }) {
    return _saveStates.deleteSaveState(romIdentity: romIdentity, slot: slot);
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
