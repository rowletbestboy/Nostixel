import 'dart:typed_data';

import 'package:sqlite3/sqlite3.dart';

import '../models/resume_state.dart';

class ResumeStateRepository {
  ResumeStateRepository(this._database) {
    _database.execute('''
      CREATE TABLE IF NOT EXISTS resume_states (
        romIdentity TEXT PRIMARY KEY NOT NULL,
        romPath TEXT NOT NULL,
        stateData BLOB NOT NULL,
        savedAt TEXT NOT NULL
      )
    ''');
  }

  final Database _database;

  Future<ResumeState?> loadResumeState(String romIdentity) async {
    final rows = _database.select(
      'SELECT * FROM resume_states WHERE romIdentity = ? LIMIT 1',
      [romIdentity],
    );
    return rows.isEmpty ? null : _fromRow(rows.single);
  }

  Future<void> saveResumeState(ResumeState state) async {
    _database.execute(
      '''
      INSERT INTO resume_states (romIdentity, romPath, stateData, savedAt)
      VALUES (?, ?, ?, ?)
      ON CONFLICT(romIdentity) DO UPDATE SET
        romPath = excluded.romPath,
        stateData = excluded.stateData,
        savedAt = excluded.savedAt
      ''',
      [
        state.romIdentity,
        state.romPath,
        state.stateData,
        state.savedAt.toUtc().toIso8601String(),
      ],
    );
  }

  Future<void> deleteResumeState(String romIdentity) async {
    _database.execute('DELETE FROM resume_states WHERE romIdentity = ?', [
      romIdentity,
    ]);
  }

  ResumeState _fromRow(Row row) {
    final data = row['stateData'];
    if (data is! Uint8List) {
      throw StateError('Resume state data is not stored as a binary blob');
    }

    return ResumeState(
      romIdentity: row['romIdentity'] as String,
      romPath: row['romPath'] as String,
      stateData: data,
      savedAt: DateTime.parse(row['savedAt'] as String),
    );
  }
}
