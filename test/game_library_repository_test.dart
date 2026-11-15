import 'package:flutter_test/flutter_test.dart';
import 'package:nostixel/core/models/game_entry.dart';
import 'package:nostixel/core/services/game_library_repository.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('only imported ROMs appear in the library with their stored paths', () {
    final database = sqlite3.openInMemory();
    addTearDown(database.close);
    final repository = GameLibraryRepository(database);

    expect(repository.loadGames(), isEmpty);

    repository.addGame(
      GameEntry(
        id: '/games/alpha.gba',
        title: 'alpha',
        developer: 'Unknown',
        fileName: 'alpha.gba',
        romPath: '/games/alpha.gba',
        lastPlayed: DateTime.utc(2025, 1, 1),
        playTimeMinutes: 0,
        favorite: false,
        coverAccent: 0xFF8B5CF6,
      ),
    );

    expect(repository.loadGames().single.romPath, '/games/alpha.gba');
  });

  test('migrates existing game metadata without showing unlinked entries', () {
    final database = sqlite3.openInMemory();
    addTearDown(database.close);
    database.execute('''
      CREATE TABLE games (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        developer TEXT NOT NULL,
        fileName TEXT NOT NULL,
        lastPlayed TEXT NOT NULL,
        playTimeMinutes INTEGER NOT NULL,
        favorite INTEGER NOT NULL,
        coverAccent INTEGER NOT NULL
      )
    ''');
    database.execute('''
      INSERT INTO games VALUES (
        'sample', 'Sample Game', 'Example', 'sample.gba',
        '2025-01-01T00:00:00.000Z', 0, 0, 4287313910
      )
    ''');

    final repository = GameLibraryRepository(database);

    expect(repository.loadGames(), isEmpty);
  });

  test('identical imported ROM content reuses one path and save identity', () {
    final database = sqlite3.openInMemory();
    addTearDown(database.close);
    final repository = GameLibraryRepository(database);

    final first = repository.registerImportedRom(
      romPath: '/private/roms/abc.gba',
      contentHash: 'a' * 64,
      displayName: 'game.gba',
    );
    final second = repository.registerImportedRom(
      romPath: '/private/roms/abc.gba',
      contentHash: 'a' * 64,
      displayName: 'another-name.gba',
    );

    expect(second.romPath, first.romPath);
    expect(second.saveIdentity, first.saveIdentity);
    expect(second.saveIdentity, 'a' * 64);
  });

  test('unique legacy content match preserves its save identity', () {
    final database = sqlite3.openInMemory();
    addTearDown(database.close);
    final repository = GameLibraryRepository(database);
    repository.addGame(
      _game(
        id: 'legacy',
        path: '/old/location/game.gba',
        title: 'Legacy title',
      ),
    );

    final imported = repository.registerImportedRom(
      romPath: '/private/roms/abc.gba',
      contentHash: 'b' * 64,
      displayName: 'game.gba',
      legacyRomPath: '/old/location/game.gba',
    );

    expect(imported.id, 'legacy');
    expect(imported.romPath, '/private/roms/abc.gba');
    expect(imported.romContentHash, 'b' * 64);
    expect(imported.saveIdentity, '/old/location/game.gba');
    expect(imported.title, 'Legacy title');
  });

  test('ambiguous legacy matches are not merged', () {
    final database = sqlite3.openInMemory();
    addTearDown(database.close);
    final repository = GameLibraryRepository(database);
    repository.addGame(
      _game(id: 'legacy-one', path: '/old/one.gba', title: 'One'),
    );
    repository.addGame(
      _game(id: 'legacy-two', path: '/old/two.gba', title: 'Two'),
    );

    final imported = repository.registerImportedRom(
      romPath: '/private/roms/abc.gba',
      contentHash: 'c' * 64,
      displayName: 'game.gba',
    );

    expect(imported.id, 'c' * 64);
    expect(imported.saveIdentity, 'c' * 64);
    expect(repository.loadGames(), hasLength(3));
    expect(
      repository.loadLegacyGames().map((game) => game.romPath),
      containsAll(['/old/one.gba', '/old/two.gba']),
    );
  });
}

GameEntry _game({
  required String id,
  required String path,
  required String title,
}) => GameEntry(
  id: id,
  title: title,
  developer: 'Unknown',
  fileName: 'game.gba',
  romPath: path,
  lastPlayed: DateTime.utc(2025, 1, 1),
  playTimeMinutes: 0,
  favorite: false,
  coverAccent: 0xFF8B5CF6,
);
