import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostixel/app/app.dart';
import 'package:nostixel/core/models/game_entry.dart';
import 'package:nostixel/core/services/rom_import_service.dart';
import 'package:nostixel/core/services/game_library_repository.dart';
import 'package:nostixel/features/emulator/emulator_page.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('imports and launches a standalone GBA', (tester) async {
    final service = _FakeRomImportService();
    await _openImports(
      tester,
      service: service,
      pickedPath: '/picked/alpha.gba',
    );

    await tester.tap(find.text('Choose ROM file'));
    await tester.pumpAndSettle();

    expect(service.importedPaths, ['/picked/alpha.gba']);
    expect(service.extractedIndexes, isEmpty);
    final player = tester.widget<EmulatorPage>(find.byType(EmulatorPage));
    expect(player.romPath, '/private/alpha.gba');
    expect(player.romIdentity, 'a' * 64);
    expect(player.gameTitle, 'Alpha');
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('auto-launches the only GBA in a ZIP', (tester) async {
    final service = _FakeRomImportService(
      entries: const [ZipRomEntry(index: 0, name: 'inside.gba', sizeBytes: 10)],
    );
    await _openImports(
      tester,
      service: service,
      pickedPath: '/picked/archive.zip',
    );

    await tester.tap(find.text('Choose ROM file'));
    await tester.pumpAndSettle();

    expect(service.inspectedPaths, ['/picked/archive.zip']);
    expect(service.extractedIndexes, [0]);
    expect(find.byType(EmulatorPage), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('keeps new and previously imported games in the library', (
    tester,
  ) async {
    final database = sqlite3.openInMemory();
    addTearDown(database.close);
    final library = GameLibraryRepository(database)
      ..addGame(
        GameEntry(
          id: 'previous',
          title: 'Previously imported',
          developer: 'Unknown',
          fileName: 'previous.gba',
          romPath: '/private/previous.gba',
          romContentHash: 'd' * 64,
          romIdentity: 'd' * 64,
          lastPlayed: DateTime.utc(2025, 1, 1),
          playTimeMinutes: 0,
          favorite: false,
          coverAccent: 0xFF8B5CF6,
        ),
      );
    await _openImports(
      tester,
      service: _FakeRomImportService(),
      pickedPath: '/picked/alpha.gba',
      library: library,
    );

    await tester.tap(find.text('Choose ROM file'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(NavigationDestination).first);
    await tester.pumpAndSettle();

    expect(find.text('alpha'), findsOneWidget);
    expect(find.text('Previously imported'), findsOneWidget);
  });

  testWidgets('requires a choice and extracts only the selected ZIP entry', (
    tester,
  ) async {
    final service = _FakeRomImportService(
      entries: const [
        ZipRomEntry(index: 0, name: 'first.gba', sizeBytes: 10),
        ZipRomEntry(index: 1, name: 'second.gba', sizeBytes: 20),
      ],
    );
    await _openImports(
      tester,
      service: service,
      pickedPath: '/picked/archive.zip',
    );

    await tester.tap(find.text('Choose ROM file'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Choose a GBA ROM'), findsOneWidget);
    await tester.tap(find.text('second.gba'));
    await tester.pumpAndSettle();

    expect(service.extractedIndexes, [1]);
    expect(service.extractedPaths, ['/picked/archive.zip']);
    final player = tester.widget<EmulatorPage>(find.byType(EmulatorPage));
    expect(player.romPath, '/private/selected.gba');
  });

  testWidgets('shows an error when the ZIP has no readable GBA', (
    tester,
  ) async {
    final service = _FakeRomImportService(entries: const []);
    await _openImports(
      tester,
      service: service,
      pickedPath: '/picked/empty.zip',
    );

    await tester.tap(find.text('Choose ROM file'));
    await tester.pumpAndSettle();

    expect(
      find.text('This ZIP archive does not contain a readable GBA ROM.'),
      findsOneWidget,
    );
    expect(service.extractedIndexes, isEmpty);
    expect(find.byType(EmulatorPage), findsNothing);
  });

  testWidgets('cancelling the multi-ROM choice extracts nothing', (
    tester,
  ) async {
    final service = _FakeRomImportService(
      entries: const [
        ZipRomEntry(index: 0, name: 'first.gba', sizeBytes: 10),
        ZipRomEntry(index: 1, name: 'second.gba', sizeBytes: 20),
      ],
    );
    await _openImports(
      tester,
      service: service,
      pickedPath: '/picked/archive.zip',
    );

    await tester.tap(find.text('Choose ROM file'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Cancel'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(service.extractedIndexes, isEmpty);
    expect(find.byType(EmulatorPage), findsNothing);
  });
}

Future<void> _openImports(
  WidgetTester tester, {
  required _FakeRomImportService service,
  required String pickedPath,
  GameLibraryRepository? library,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        libraryProvider.overrideWith(
          (ref) async => library?.loadGames() ?? const <GameEntry>[],
        ),
        romImportServiceProvider.overrideWithValue(service),
        romFilePickerProvider.overrideWith(
          (ref) =>
              () async => pickedPath,
        ),
        importedRomRegistrarProvider.overrideWith((ref) {
          return (rom, displayName) async {
            if (library != null) {
              return library.registerImportedRom(
                romPath: rom.romPath,
                contentHash: rom.contentSha256,
                displayName: displayName,
              );
            }
            return GameEntry(
              id: rom.contentSha256,
              title: 'Alpha',
              developer: 'Unknown',
              fileName: displayName,
              romPath: rom.romPath,
              romContentHash: rom.contentSha256,
              romIdentity: rom.contentSha256,
              lastPlayed: DateTime.utc(2025, 1, 1),
              playTimeMinutes: 0,
              favorite: false,
              coverAccent: 0xFF8B5CF6,
            );
          };
        }),
        emulatorBridgeProvider.overrideWith(
          (ref) async => throw StateError('test bridge unavailable'),
        ),
      ],
      child: const NostixelApp(),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byType(NavigationDestination).at(2));
  await tester.pumpAndSettle();
}

class _FakeRomImportService extends RomImportService {
  _FakeRomImportService({this.entries = const []}) : super();

  final List<ZipRomEntry> entries;
  final importedPaths = <String>[];
  final inspectedPaths = <String>[];
  final extractedPaths = <String>[];
  final extractedIndexes = <int>[];

  @override
  Future<ImportedRomFile> importGba(String sourcePath) async {
    importedPaths.add(sourcePath);
    return const ImportedRomFile(
      romPath: '/private/alpha.gba',
      contentSha256:
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
    );
  }

  @override
  Future<ZipInspection> inspectZip(String sourcePath) async {
    inspectedPaths.add(sourcePath);
    return ZipInspection(
      archiveSha256:
          'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
      entries: entries,
    );
  }

  @override
  Future<ImportedRomFile> extractZipRom({
    required String sourcePath,
    required String archiveSha256,
    required int entryIndex,
  }) async {
    extractedPaths.add(sourcePath);
    extractedIndexes.add(entryIndex);
    return const ImportedRomFile(
      romPath: '/private/selected.gba',
      contentSha256:
          'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
    );
  }
}
