import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nostixel/core/models/save_state.dart';
import 'package:nostixel/core/services/save_state_repository.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('save slots persist binary state and stay scoped to each ROM', () async {
    final database = sqlite3.openInMemory();
    addTearDown(database.close);
    final repository = SaveStateRepository(database);

    await repository.saveSaveState(
      SaveState(
        romPath: 'games/alpha.gba',
        slot: 1,
        stateData: Uint8List.fromList([0, 255, 17]),
        lastSavedAt: DateTime.utc(2025, 1, 1),
      ),
    );
    await repository.saveSaveState(
      SaveState(
        romPath: 'games/beta.gba',
        slot: 1,
        stateData: Uint8List.fromList([8, 9]),
        lastSavedAt: DateTime.utc(2025, 1, 2),
      ),
    );
    await repository.saveSaveState(
      SaveState(
        romPath: 'games/alpha.gba',
        slot: 1,
        stateData: Uint8List.fromList([4, 0, 251]),
        lastSavedAt: DateTime.utc(2025, 1, 3),
      ),
    );
    await repository.saveSaveState(
      SaveState(
        romPath: 'games/alpha.gba',
        slot: 2,
        stateData: Uint8List.fromList([5, 6]),
        lastSavedAt: DateTime.utc(2025, 1, 4),
      ),
    );

    final alphaState = await repository.loadSaveState(
      romIdentity: 'games/alpha.gba',
      slot: 1,
    );
    final alphaSlotTwo = await repository.loadSaveState(
      romIdentity: 'games/alpha.gba',
      slot: 2,
    );
    final betaState = await repository.loadSaveState(
      romIdentity: 'games/beta.gba',
      slot: 1,
    );

    expect(alphaState?.stateData, orderedEquals([4, 0, 251]));
    expect(alphaSlotTwo?.stateData, orderedEquals([5, 6]));
    expect(betaState?.stateData, orderedEquals([8, 9]));
    expect(
      await repository.loadSaveStates(romIdentity: 'games/alpha.gba'),
      hasLength(2),
    );
    expect(await repository.loadSaveStates(), hasLength(3));
  });

  test('save state slots are limited to the supported range', () {
    expect(
      () => SaveState(
        romPath: 'games/alpha.gba',
        slot: 4,
        stateData: Uint8List.fromList([1]),
        lastSavedAt: DateTime.utc(2025, 1, 1),
      ),
      throwsArgumentError,
    );
  });

  test(
    'legacy migration preserves all slots and their display paths',
    () async {
      final database = sqlite3.openInMemory();
      addTearDown(database.close);
      database.execute('''
      CREATE TABLE save_states (
        romPath TEXT NOT NULL,
        slot INTEGER NOT NULL,
        stateData BLOB NOT NULL,
        lastSavedAt TEXT NOT NULL,
        PRIMARY KEY (romPath, slot)
      )
    ''');
      for (var slot = 1; slot <= SaveState.slotCount; slot++) {
        database.execute('INSERT INTO save_states VALUES (?, ?, ?, ?)', [
          '/legacy/game.gba',
          slot,
          Uint8List.fromList([slot, 255 - slot]),
          '2025-01-0${slot}T00:00:00.000Z',
        ]);
      }

      final repository = SaveStateRepository(database);
      final migrated = await repository.loadSaveStates(
        romIdentity: '/legacy/game.gba',
      );

      expect(migrated.map((save) => save.slot), [1, 2, 3]);
      expect(
        migrated.every((save) => save.romPath == '/legacy/game.gba'),
        isTrue,
      );
      expect(
        migrated.every((save) => save.romIdentity == '/legacy/game.gba'),
        isTrue,
      );
      expect(migrated.map((save) => save.stateData.first), [1, 2, 3]);
    },
  );
}
