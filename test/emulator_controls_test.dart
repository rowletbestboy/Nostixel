import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostixel/features/emulator/emulator_controls.dart';

void main() {
  testWidgets('A and B can be held simultaneously and released independently', (
    tester,
  ) async {
    final events = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EmulatorControls(
            pressedButtons: const {},
            onButtonChanged: (button, pressed) {
              events.add('${button.name}:$pressed');
            },
          ),
        ),
      ),
    );

    final a = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('gba-a'))),
      pointer: 1,
    );
    await tester.pump();
    final b = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('gba-b'))),
      pointer: 2,
    );
    await tester.pump();

    await a.up();
    await tester.pump();
    await b.up();
    await tester.pump();

    expect(events, ['a:true', 'b:true', 'a:false', 'b:false']);
  });

  testWidgets('moving a held finger off a button releases it', (tester) async {
    final events = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EmulatorControls(
            pressedButtons: const {},
            onButtonChanged: (button, pressed) {
              events.add('${button.name}:$pressed');
            },
          ),
        ),
      ),
    );

    final a = await tester.startGesture(
      tester.getCenter(find.byKey(const ValueKey('gba-a'))),
    );
    await tester.pump();
    await a.moveBy(const Offset(-160, 0));
    await tester.pump();

    expect(events, ['a:true', 'a:false']);
  });

  testWidgets('controls fit a narrow phone while keeping touch targets large', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: 272,
              child: EmulatorControls(
                pressedButtons: const {},
                onButtonChanged: (_, _) {},
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byKey(const ValueKey('gba-up'))).width, 48);
    expect(tester.getSize(find.byKey(const ValueKey('gba-up'))).height, 48);
    expect(tester.getSize(find.byKey(const ValueKey('gba-a'))).width, 56);
    final a = tester.getRect(find.byKey(const ValueKey('gba-a')));
    final b = tester.getRect(find.byKey(const ValueKey('gba-b')));
    expect(b.left - a.right, greaterThanOrEqualTo(16));
    expect(tester.takeException(), isNull);
  });

  testWidgets('portrait shoulder controls use L and R text labels', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 360,
          child: EmulatorControls(
            pressedButtons: const {},
            onButtonChanged: (_, _) {},
          ),
        ),
      ),
    );

    expect(find.text('L'), findsOneWidget);
    expect(find.text('R'), findsOneWidget);
  });

  testWidgets('overlay controls stay at the screen edges and send input', (
    tester,
  ) async {
    final events = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox(
            width: 800,
            height: 400,
            child: EmulatorControls(
              pressedButtons: const {},
              overlay: true,
              onButtonChanged: (button, pressed) {
                events.add('${button.name}:$pressed');
              },
            ),
          ),
        ),
      ),
    );

    final left = tester.getCenter(find.bySemanticsLabel('D-pad left'));
    final buttonB = tester.getCenter(find.bySemanticsLabel('B'));
    final buttonA = tester.getCenter(find.bySemanticsLabel('A'));
    final shoulderL = tester.getCenter(find.byKey(const ValueKey('gba-l')));
    final shoulderR = tester.getCenter(find.byKey(const ValueKey('gba-r')));

    expect(left.dx, lessThan(200));
    expect(left.dy, greaterThan(200));
    expect(buttonB.dx, lessThan(buttonA.dx));
    expect(buttonA.dx, greaterThan(600));
    expect(buttonA.dy, greaterThan(200));
    expect(shoulderL.dy, lessThan(left.dy));
    expect(shoulderR.dx, greaterThan(700));

    await tester.tap(find.byKey(const ValueKey('gba-a')));
    expect(events, ['a:true', 'a:false']);
  });

  testWidgets('D-pad has four bare circles with larger triangular arrows', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 164,
          height: 300,
          child: EmulatorControls(
            pressedButtons: const {},
            overlay: true,
            overlayGroup: EmulatorControlGroup.left,
            onButtonChanged: (_, _) {},
          ),
        ),
      ),
    );

    const directions = {
      'up': Icons.arrow_drop_up_rounded,
      'left': Icons.arrow_left_rounded,
      'right': Icons.arrow_right_rounded,
      'down': Icons.arrow_drop_down_rounded,
    };
    for (final entry in directions.entries) {
      final direction = find.byKey(ValueKey('gba-${entry.key}'));
      final decoration = tester.widget<DecoratedBox>(
        find.descendant(of: direction, matching: find.byType(DecoratedBox)),
      );
      expect(
        (decoration.decoration as BoxDecoration).borderRadius,
        BorderRadius.circular(25),
      );
      expect(
        tester
            .widget<Icon>(
              find.descendant(of: direction, matching: find.byType(Icon)),
            )
            .icon,
        entry.value,
      );
      expect(
        tester
            .widget<Icon>(
              find.descendant(of: direction, matching: find.byType(Icon)),
            )
            .size,
        greaterThan(24),
      );
      expect(
        find.ancestor(of: direction, matching: find.byType(DecoratedBox)),
        findsNothing,
      );
    }

    expect(find.byType(Container), findsNothing);
  });

  testWidgets('portrait D-pad uses bare circles and larger direction arrows', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 360,
          child: EmulatorControls(
            pressedButtons: const {},
            onButtonChanged: (_, _) {},
          ),
        ),
      ),
    );

    final up = find.byKey(const ValueKey('gba-up'));
    expect(
      tester
          .widget<Icon>(find.descendant(of: up, matching: find.byType(Icon)))
          .size,
      greaterThan(24),
    );
    expect(
      find.ancestor(of: up, matching: find.byType(DecoratedBox)),
      findsNothing,
    );
  });

  testWidgets('landscape side controls show L and R without utility buttons', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 328,
          height: 360,
          child: Row(
            children: [
              SizedBox(
                width: 164,
                child: EmulatorControls(
                  pressedButtons: const {},
                  overlay: true,
                  overlayGroup: EmulatorControlGroup.left,
                  onButtonChanged: (_, _) {},
                ),
              ),
              SizedBox(
                width: 164,
                child: EmulatorControls(
                  pressedButtons: const {},
                  overlay: true,
                  overlayGroup: EmulatorControlGroup.right,
                  onButtonChanged: (_, _) {},
                ),
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('L'), findsOneWidget);
    expect(find.text('R'), findsOneWidget);
    expect(find.text('SELECT'), findsNothing);
    expect(find.text('START'), findsNothing);

    final shoulderL = tester.getRect(find.byKey(const ValueKey('gba-l')));
    final shoulderR = tester.getRect(find.byKey(const ValueKey('gba-r')));
    final buttonB = tester.getRect(find.byKey(const ValueKey('gba-b')));
    final buttonA = tester.getRect(find.byKey(const ValueKey('gba-a')));
    expect(shoulderL.left, 0);
    expect(shoulderL.top, 4);
    expect(shoulderR.right, 328);
    expect(shoulderR.top, 4);
    expect(buttonA.left - buttonB.right, greaterThanOrEqualTo(16));
  });
}
