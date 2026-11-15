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
    expect(tester.takeException(), isNull);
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
}
