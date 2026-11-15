import 'dart:typed_data';

import 'package:sqlite3/sqlite3.dart';

import '../models/save_state.dart';

class SaveStateRepository {
  SaveStateRepository(Database database) : _database = database {
    final tables = _database.select(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name = 'save_states'",
    );
    if (tables.isEmpty) {
      _createSaveStatesTable('save_states');
    } else {
      final columns = _database
          .select('PRAGMA table_info(save_states)')
          .map((row) => row['name'] as String)
          .toSet();
      if (!columns.contains('romIdentity')) {
        _migrateLegacySaveStates();
      }
    }
  }

  final Database _database;

  Future<List<SaveState>> loadSaveStates({String? romIdentity}) async {
    final rows = romIdentity == null
        ? _database.select(
            'SELECT * FROM save_states ORDER BY lastSavedAt DESC',
          )
        : _database.select(
            'SELECT * FROM save_states WHERE romIdentity = ? ORDER BY slot',
            [romIdentity],
          );
    return rows.map(_fromRow).toList(growable: false);
  }

  Future<SaveState?> loadSaveState({
    required String romIdentity,
    required int slot,
  }) async {
    if (slot < 1 || slot > SaveState.slotCount) {
      throw ArgumentError.value(slot, 'slot');
    }

    final rows = _database.select(
      'SELECT * FROM save_states WHERE romIdentity = ? AND slot = ? LIMIT 1',
      [romIdentity, slot],
    );
    return rows.isEmpty ? null : _fromRow(rows.first);
  }

  Future<void> saveSaveState(SaveState saveState) async {
    _database.execute(
      '''
      INSERT OR REPLACE INTO save_states
        (romIdentity, romPath, slot, stateData, lastSavedAt)
      VALUES (?, ?, ?, ?, ?)
      ''',
      [
        saveState.romIdentity,
        saveState.romPath,
        saveState.slot,
        saveState.stateData,
        saveState.lastSavedAt.toUtc().toIso8601String(),
      ],
    );
  }

  Future<void> deleteSaveState({
    required String romIdentity,
    required int slot,
  }) async {
    if (slot < 1 || slot > SaveState.slotCount) {
      throw ArgumentError.value(slot, 'slot');
    }

    _database.execute(
      'DELETE FROM save_states WHERE romIdentity = ? AND slot = ?',
      [romIdentity, slot],
    );
  }

  void _createSaveStatesTable(String tableName) {
    _database.execute('''
      CREATE TABLE $tableName (
        romIdentity TEXT NOT NULL,
        romPath TEXT NOT NULL,
        slot INTEGER NOT NULL CHECK (slot BETWEEN 1 AND ${SaveState.slotCount}),
        stateData BLOB NOT NULL,
        lastSavedAt TEXT NOT NULL,
        PRIMARY KEY (romIdentity, slot)
      )
    ''');
  }

  void _migrateLegacySaveStates() {
    _database.execute('BEGIN IMMEDIATE');
    try {
      _database.execute('DROP TABLE IF EXISTS save_states_migrating');
      _createSaveStatesTable('save_states_migrating');
      _database.execute('''
        INSERT INTO save_states_migrating
          (romIdentity, romPath, slot, stateData, lastSavedAt)
        SELECT romPath, romPath, slot, stateData, lastSavedAt
        FROM save_states
      ''');
      _database.execute('DROP TABLE save_states');
      _database.execute(
        'ALTER TABLE save_states_migrating RENAME TO save_states',
      );
      _database.execute('COMMIT');
    } catch (error) {
      _database.execute('ROLLBACK');
      rethrow;
    }
  }

  SaveState _fromRow(Row row) {
    final data = row['stateData'];
    if (data is! Uint8List) {
      throw StateError('Save state data is not stored as a binary blob');
    }

    return SaveState(
      romPath: row['romPath'] as String,
      romIdentity: row['romIdentity'] as String,
      slot: row['slot'] as int,
      stateData: data,
      lastSavedAt: DateTime.parse(row['lastSavedAt'] as String),
    );
  }
}
