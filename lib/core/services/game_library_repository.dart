import 'package:sqlite3/sqlite3.dart';

import '../models/game_entry.dart';

class GameLibraryRepository {
  GameLibraryRepository(this._database) {
    _database.execute('''
      CREATE TABLE IF NOT EXISTS games (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        developer TEXT NOT NULL,
        fileName TEXT NOT NULL,
        lastPlayed TEXT NOT NULL,
        playTimeMinutes INTEGER NOT NULL,
        favorite INTEGER NOT NULL,
        coverAccent INTEGER NOT NULL,
        romPath TEXT,
        romContentHash TEXT,
        romIdentity TEXT
      )
    ''');

    final columns = _database
        .select('PRAGMA table_info(games)')
        .map((row) => row['name'] as String)
        .toSet();
    if (!columns.contains('romPath')) {
      _database.execute('ALTER TABLE games ADD COLUMN romPath TEXT');
    }
    if (!columns.contains('romContentHash')) {
      _database.execute('ALTER TABLE games ADD COLUMN romContentHash TEXT');
    }
    if (!columns.contains('romIdentity')) {
      _database.execute('ALTER TABLE games ADD COLUMN romIdentity TEXT');
    }
  }

  final Database _database;

  List<GameEntry> loadGames() {
    final rows = _database.select(
      "SELECT * FROM games WHERE romPath IS NOT NULL AND romPath != '' "
      'ORDER BY lastPlayed DESC',
    );
    return rows.map<GameEntry>((row) => GameEntry.fromMap(row)).toList();
  }

  void addGame(GameEntry game) {
    final romPath = game.romPath;
    if (romPath == null || romPath.isEmpty) {
      throw ArgumentError.value(
        romPath,
        'game.romPath',
        'must be a non-empty ROM path',
      );
    }

    _database.execute(
      '''
        INSERT INTO games (
          id, title, developer, fileName, lastPlayed,
          playTimeMinutes, favorite, coverAccent, romPath,
          romContentHash, romIdentity
        ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT(id) DO UPDATE SET
          title = excluded.title,
          developer = excluded.developer,
          fileName = excluded.fileName,
          lastPlayed = excluded.lastPlayed,
          playTimeMinutes = excluded.playTimeMinutes,
          favorite = excluded.favorite,
          coverAccent = excluded.coverAccent,
          romPath = excluded.romPath,
          romContentHash = excluded.romContentHash,
          romIdentity = excluded.romIdentity
      ''',
      [
        game.id,
        game.title,
        game.developer,
        game.fileName,
        game.lastPlayed.toUtc().toIso8601String(),
        game.playTimeMinutes,
        game.favorite ? 1 : 0,
        game.coverAccent,
        romPath,
        game.romContentHash,
        game.romIdentity,
      ],
    );
  }

  List<GameEntry> loadLegacyGames() {
    final rows = _database.select(
      "SELECT * FROM games WHERE romPath IS NOT NULL AND romPath != '' "
      'AND romIdentity IS NULL',
    );
    return rows.map<GameEntry>((row) => GameEntry.fromMap(row)).toList();
  }

  GameEntry? findByContentHash(String contentHash) {
    final rows = _database.select(
      'SELECT * FROM games WHERE romContentHash = ? LIMIT 1',
      [contentHash],
    );
    return rows.isEmpty ? null : GameEntry.fromMap(rows.single);
  }

  GameEntry registerImportedRom({
    required String romPath,
    required String contentHash,
    required String displayName,
    String? legacyRomPath,
  }) {
    final existing = findByContentHash(contentHash);
    if (existing != null) return existing;

    if (legacyRomPath != null) {
      final rows = _database.select(
        'SELECT * FROM games WHERE romPath = ? AND romIdentity IS NULL LIMIT 2',
        [legacyRomPath],
      );
      if (rows.length == 1) {
        final legacy = GameEntry.fromMap(rows.single);
        final migrated = GameEntry(
          id: legacy.id,
          title: legacy.title,
          developer: legacy.developer,
          fileName: legacy.fileName,
          romPath: romPath,
          romContentHash: contentHash,
          romIdentity: legacyRomPath,
          lastPlayed: legacy.lastPlayed,
          playTimeMinutes: legacy.playTimeMinutes,
          favorite: legacy.favorite,
          coverAccent: legacy.coverAccent,
        );
        addGame(migrated);
        return migrated;
      }
    }

    final title = displayName.replaceFirst(
      RegExp(r'\.gba$', caseSensitive: false),
      '',
    );
    final imported = GameEntry(
      id: contentHash,
      title: title.isEmpty ? displayName : title,
      developer: 'Unknown',
      fileName: displayName,
      romPath: romPath,
      romContentHash: contentHash,
      romIdentity: contentHash,
      lastPlayed: DateTime.now().toUtc(),
      playTimeMinutes: 0,
      favorite: false,
      coverAccent: 0xFF8B5CF6,
    );
    addGame(imported);
    return imported;
  }
}
