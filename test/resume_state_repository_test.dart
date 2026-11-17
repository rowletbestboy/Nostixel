import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nostixel/core/models/resume_state.dart';
import 'package:nostixel/core/services/resume_state_repository.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('stores one replaceable resume snapshot per ROM', () async {
    final database = sqlite3.openInMemory();
    addTearDown(database.close);
    final repository = ResumeStateRepository(database);

    await repository.saveResumeState(
      ResumeState(
        romIdentity: 'alpha',
        romPath: 'games/alpha.gba',
        stateData: Uint8List.fromList([1, 2]),
        savedAt: DateTime.utc(2025, 1, 1),
      ),
    );
    await repository.saveResumeState(
      ResumeState(
        romIdentity: 'alpha',
        romPath: 'games/alpha.gba',
        stateData: Uint8List.fromList([3, 4]),
        savedAt: DateTime.utc(2025, 1, 2),
      ),
    );
    await repository.saveResumeState(
      ResumeState(
        romIdentity: 'beta',
        romPath: 'games/beta.gba',
        stateData: Uint8List.fromList([5, 6]),
        savedAt: DateTime.utc(2025, 1, 3),
      ),
    );

    final alpha = await repository.loadResumeState('alpha');
    final beta = await repository.loadResumeState('beta');
    expect(alpha?.stateData, orderedEquals([3, 4]));
    expect(alpha?.savedAt, DateTime.utc(2025, 1, 2));
    expect(beta?.stateData, orderedEquals([5, 6]));

    await repository.deleteResumeState('alpha');
    expect(await repository.loadResumeState('alpha'), isNull);
    expect(await repository.loadResumeState('beta'), isNotNull);
  });
}
