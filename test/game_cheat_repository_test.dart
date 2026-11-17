import 'package:flutter_test/flutter_test.dart';
import 'package:nostixel/core/models/game_cheat.dart';
import 'package:nostixel/core/services/game_cheat_repository.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test('cheats can be created, updated, deleted, and scoped by ROM', () async {
    final database = sqlite3.openInMemory();
    addTearDown(database.close);
    final repository = GameCheatRepository(database);

    await repository.saveGameCheat(
      GameCheat(
        id: 'alpha-code',
        romIdentity: 'alpha',
        name: 'Alpha code',
        code: '0123456789ABCDEF',
        enabled: true,
      ),
    );
    await repository.saveGameCheat(
      GameCheat(
        id: 'beta-code',
        romIdentity: 'beta',
        name: 'Beta code',
        code: 'FEDCBA9876543210',
        enabled: true,
      ),
    );
    await repository.saveGameCheat(
      GameCheat(
        id: 'alpha-code',
        romIdentity: 'alpha',
        name: 'Updated alpha',
        code: '0123456789ABCDEF',
        enabled: false,
      ),
    );

    final alpha = await repository.loadGameCheats('alpha');
    final beta = await repository.loadGameCheats('beta');
    expect(alpha, hasLength(1));
    expect(alpha.single.name, 'Updated alpha');
    expect(alpha.single.enabled, isFalse);
    expect(beta.single.name, 'Beta code');

    await repository.deleteGameCheat('alpha', 'alpha-code');
    expect(await repository.loadGameCheats('alpha'), isEmpty);
    expect(await repository.loadGameCheats('beta'), hasLength(1));
  });
}
