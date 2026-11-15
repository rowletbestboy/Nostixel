import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/app_settings.dart';
import '../core/models/game_entry.dart';
import '../core/services/emulator_bridge.dart';
import '../core/services/rom_import_service.dart';
import '../core/services/storage_service.dart';
import 'router.dart';
import 'theme/app_theme.dart';

final storageServiceProvider = FutureProvider<StorageService>(
  (ref) async => StorageService.init(),
);

final libraryProvider = FutureProvider<List<GameEntry>>((ref) async {
  final storage = await ref.watch(storageServiceProvider.future);
  return storage.loadGames();
});

final settingsProvider = FutureProvider<AppSettings>((ref) async {
  final storage = await ref.watch(storageServiceProvider.future);
  return storage.loadSettings();
});

final emulatorBridgeProvider = FutureProvider<EmulatorBridge>((ref) async {
  return EmulatorBridge.load();
});

final romImportServiceProvider = Provider<RomImportService>(
  (ref) => RomImportService(),
);

typedef RomFilePicker = Future<String?> Function();
typedef ImportedRomRegistrar =
    Future<GameEntry> Function(ImportedRomFile rom, String displayName);

final romFilePickerProvider = Provider<RomFilePicker>((ref) {
  return () async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['gba', 'zip'],
    );
    if (files.isEmpty) return null;
    return files.single.path;
  };
});

final importedRomRegistrarProvider = Provider<ImportedRomRegistrar>((ref) {
  return (rom, displayName) async {
    final storage = await ref.read(storageServiceProvider.future);
    final game = await storage.registerImportedRom(
      rom: rom,
      displayName: displayName,
    );
    final romPath = game.romPath;
    final romIdentity = game.saveIdentity;
    if (romPath == null || romIdentity == null) {
      throw StateError('The imported ROM was not saved to the library.');
    }
    await storage.saveSelectedRomPath(romPath);
    await storage.saveSelectedRomIdentity(romIdentity);
    return game;
  };
});

class NostixelApp extends ConsumerWidget {
  const NostixelApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'NOSTIXEL',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: router,
    );
  }
}
