import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostixel/core/models/app_settings.dart';
import 'package:nostixel/features/emulator/emulator_player_layout.dart';
import 'package:nostixel/features/emulator/player_menu.dart';

void main() {
  testWidgets('portrait layout places the game above the controls', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EmulatorPlayerLayout(
            frame: const ColoredBox(
              key: ValueKey('frame'),
              color: Colors.black,
            ),
            controls: const SizedBox(key: ValueKey('controls'), height: 240),
            leftControls: const SizedBox(key: ValueKey('left-controls')),
            rightControls: const SizedBox(key: ValueKey('right-controls')),
            settings: AppSettings.defaults(),
            onMenu: _noop,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester.getCenter(find.byKey(const ValueKey('frame'))).dy,
      lessThan(tester.getCenter(find.byKey(const ValueKey('controls'))).dy),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('landscape layout centers the screen between control groups', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EmulatorPlayerLayout(
            frame: const ColoredBox(
              key: ValueKey('frame'),
              color: Colors.black,
            ),
            controls: const SizedBox(key: ValueKey('controls')),
            leftControls: const SizedBox(key: ValueKey('left-controls')),
            rightControls: const SizedBox(key: ValueKey('right-controls')),
            settings: AppSettings.defaults(),
            onMenu: _noop,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final frame = tester.getCenter(find.byKey(const ValueKey('frame')));
    expect(
      tester.getCenter(find.byKey(const ValueKey('left-controls'))).dx,
      lessThan(frame.dx),
    );
    expect(
      tester.getCenter(find.byKey(const ValueKey('right-controls'))).dx,
      greaterThan(frame.dx),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('landscape layout swaps control groups for left-handed play', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 360);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EmulatorPlayerLayout(
            frame: const ColoredBox(
              key: ValueKey('frame'),
              color: Colors.black,
            ),
            controls: const SizedBox(key: ValueKey('controls')),
            leftControls: const SizedBox(
              key: ValueKey('left-controls'),
              width: 100,
            ),
            rightControls: const SizedBox(
              key: ValueKey('right-controls'),
              width: 100,
            ),
            settings: AppSettings.defaults().copyWith(leftHandedControls: true),
            onMenu: _noop,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final frame = tester.getCenter(find.byKey(const ValueKey('frame')));
    expect(
      tester.getCenter(find.byKey(const ValueKey('right-controls'))).dx,
      lessThan(frame.dx),
    );
    expect(
      tester.getCenter(find.byKey(const ValueKey('left-controls'))).dx,
      greaterThan(frame.dx),
    );
    expect(tester.takeException(), isNull);
  });
}

void _noop(PlayerMenuAction action) {}
