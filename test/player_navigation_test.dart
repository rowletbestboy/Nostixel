import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostixel/app/app.dart';
import 'package:nostixel/app/router.dart';
import 'package:nostixel/core/models/game_entry.dart';
import 'package:nostixel/features/emulator/emulator_launch_request.dart';
import 'package:nostixel/features/emulator/emulator_page.dart';

void main() {
  testWidgets('library game opens player outside the app shell', (
    tester,
  ) async {
    const romPath = '/games/alpha.gba';
    final game = GameEntry(
      id: romPath,
      title: 'Alpha',
      developer: 'Unknown',
      fileName: 'alpha.gba',
      romPath: romPath,
      lastPlayed: DateTime.utc(2025, 1, 1),
      playTimeMinutes: 0,
      favorite: false,
      coverAccent: 0xFF8B5CF6,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          libraryProvider.overrideWith((ref) async => [game]),
          emulatorBridgeProvider.overrideWith(
            (ref) async => throw StateError('test bridge unavailable'),
          ),
        ],
        child: const NostixelApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'assets/Nostixel clean no text.png',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Alpha'));
    await tester.pumpAndSettle();

    final player = tester.widget<EmulatorPage>(find.byType(EmulatorPage));
    expect(player.romPath, romPath);
    expect(player.gameTitle, 'Alpha');
    expect(player.immersive, isTrue);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('player route rejects a missing or mismatched launch request', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const NostixelApp(),
      ),
    );

    final router = container.read(routerProvider);
    router.go('/player?romIdentity=expected');
    await tester.pumpAndSettle();
    expect(find.text('Unable to open this game.'), findsOneWidget);
    expect(find.byType(EmulatorPage), findsNothing);
    expect(find.byType(NavigationBar), findsNothing);

    router.go(
      '/player?romIdentity=expected',
      extra: const EmulatorLaunchRequest(
        romPath: '/games/alpha.gba',
        romIdentity: 'different',
        title: 'Alpha',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Unable to open this game.'), findsOneWidget);
    expect(find.byType(EmulatorPage), findsNothing);
  });
}
