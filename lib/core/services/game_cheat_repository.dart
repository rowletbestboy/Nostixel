import 'package:sqlite3/sqlite3.dart';

import '../models/game_cheat.dart';

class GameCheatRepository {
  GameCheatRepository(this._database) {
    _database.execute('''
      CREATE TABLE IF NOT EXISTS game_cheats (
        romIdentity TEXT NOT NULL,
        id TEXT NOT NULL,
        name TEXT NOT NULL,
        code TEXT NOT NULL,
        enabled INTEGER NOT NULL,
        PRIMARY KEY (romIdentity, id)
      )
    ''');
  }

  final Database _database;

  Future<List<GameCheat>> loadGameCheats(String romIdentity) async {
    final rows = _database.select(
      'SELECT * FROM game_cheats WHERE romIdentity = ? ORDER BY id',
      [romIdentity],
    );
    return rows.map(_fromRow).toList(growable: false);
  }

  Future<void> saveGameCheat(GameCheat cheat) async {
    _database.execute(
      '''
      INSERT INTO game_cheats (romIdentity, id, name, code, enabled)
      VALUES (?, ?, ?, ?, ?)
      ON CONFLICT(romIdentity, id) DO UPDATE SET
        name = excluded.name,
        code = excluded.code,
        enabled = excluded.enabled
      ''',
      [
        cheat.romIdentity,
        cheat.id,
        cheat.name,
        cheat.code,
        cheat.enabled ? 1 : 0,
      ],
    );
  }

  Future<void> deleteGameCheat(String romIdentity, String id) async {
    _database.execute(
      'DELETE FROM game_cheats WHERE romIdentity = ? AND id = ?',
      [romIdentity, id],
    );
  }

  GameCheat _fromRow(Row row) => GameCheat(
    id: row['id'] as String,
    romIdentity: row['romIdentity'] as String,
    name: row['name'] as String,
    code: row['code'] as String,
    enabled: (row['enabled'] as int) != 0,
  );
}
