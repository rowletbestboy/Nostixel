import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostixel/core/models/app_settings.dart';
import 'package:nostixel/core/models/emulator_input.dart';
import 'package:nostixel/features/emulator/emulator_controls.dart';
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

  testWidgets('portrait frame uses full width while preserving 3:2', (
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
            controls: const SizedBox(height: 240),
            leftControls: const SizedBox(),
            rightControls: const SizedBox(),
            settings: AppSettings.defaults(),
            onMenu: _noop,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final size = tester.getSize(find.byKey(const ValueKey('frame')));
    expect(size.width, 360);
    expect(size.width / size.height, closeTo(3 / 2, 0.001));
  });

  testWidgets('landscape frame stretches to the top and bottom edges', (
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
            frame: const AspectRatio(
              aspectRatio: 3 / 2,
              child: ColoredBox(key: ValueKey('frame'), color: Colors.black),
            ),
            controls: const SizedBox(),
            leftControls: EmulatorControls(
              pressedButtons: const {},
              overlay: true,
              overlayGroup: EmulatorControlGroup.left,
              onButtonChanged: _noopButton,
            ),
            rightControls: EmulatorControls(
              pressedButtons: const {},
              overlay: true,
              overlayGroup: EmulatorControlGroup.right,
              onButtonChanged: _noopButton,
            ),
            settings: AppSettings.defaults(),
            onMenu: _noop,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final frameRect = tester.getRect(find.byKey(const ValueKey('frame')));
    expect(frameRect.width, 472);
    expect(frameRect.height, 360);
    expect(frameRect.top, 0);
    expect(frameRect.bottom, 360);
    expect(frameRect.center.dx, 400);
    expect(
      tester
          .getRect(find.byType(PlayerMenu))
          .overlaps(tester.getRect(find.byKey(const ValueKey('gba-r')))),
      isFalse,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('landscape aligns shoulder controls with top-center menu', (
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
            frame: const ColoredBox(color: Colors.black),
            controls: const SizedBox(),
            leftControls: EmulatorControls(
              pressedButtons: const {},
              overlay: true,
              overlayGroup: EmulatorControlGroup.left,
              onButtonChanged: _noopButton,
            ),
            rightControls: EmulatorControls(
              pressedButtons: const {},
              overlay: true,
              overlayGroup: EmulatorControlGroup.right,
              onButtonChanged: _noopButton,
            ),
            settings: AppSettings.defaults(),
            onMenu: _noop,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final left = tester.getRect(find.byKey(const ValueKey('gba-l')));
    final menu = tester.getRect(find.byType(PlayerMenu));
    final right = tester.getRect(find.byKey(const ValueKey('gba-r')));
    expect(left.top, menu.top);
    expect(right.top, menu.top);
    expect(menu.center.dx, 400);
    expect(tester.takeException(), isNull);
  });

  testWidgets('landscape floats START and SELECT over the game screen', (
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
            controls: const SizedBox(),
            leftControls: EmulatorControls(
              pressedButtons: const {},
              overlay: true,
              overlayGroup: EmulatorControlGroup.left,
              onButtonChanged: _noopButton,
            ),
            rightControls: EmulatorControls(
              pressedButtons: const {},
              overlay: true,
              overlayGroup: EmulatorControlGroup.right,
              onButtonChanged: _noopButton,
            ),
            centerControls: EmulatorControls(
              pressedButtons: const {},
              overlay: true,
              overlayGroup: EmulatorControlGroup.center,
              onButtonChanged: _noopButton,
            ),
            settings: AppSettings.defaults(),
            onMenu: _noop,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final frame = tester.getRect(find.byKey(const ValueKey('frame')));
    final select = tester.getRect(find.byKey(const ValueKey('gba-select')));
    final start = tester.getRect(find.byKey(const ValueKey('gba-start')));
    expect(select.center.dx, lessThan(start.center.dx));
    expect((select.center.dx + start.center.dx) / 2, 400);
    expect(frame.overlaps(select), isTrue);
    expect(frame.overlaps(start), isTrue);
    expect(select.bottom, lessThan(frame.bottom));
    expect(start.bottom, lessThan(frame.bottom));
    expect(tester.takeException(), isNull);
  });
}

void _noop(PlayerMenuAction action) {}

void _noopButton(EmulatorInputButton button, bool pressed) {}
