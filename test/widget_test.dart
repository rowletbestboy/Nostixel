// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nostixel/app/app.dart';
import 'package:nostixel/core/models/app_settings.dart';
import 'package:nostixel/core/models/emulator_input.dart';
import 'package:nostixel/features/settings/settings_page.dart';

void main() {
  testWidgets('Nostixel app loads the library screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: NostixelApp()));

    expect(find.text('Library'), findsWidgets);
  });

  testWidgets('settings expose automatic saving in Misc', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith((ref) async => AppSettings.defaults()),
          appVersionProvider.overrideWith((ref) async => '1.0.0'),
        ],
        child: const MaterialApp(home: SettingsPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Misc'));
    await tester.pumpAndSettle();

    expect(find.text('Auto-save on close'), findsOneWidget);
  });

  test('Emulator input bitmasks match the GBA key ordering', () {
    expect(EmulatorInputButton.a.bitValue, 1 << EmulatorInputButton.a.index);
    expect(EmulatorInputButton.b.bitValue, 1 << EmulatorInputButton.b.index);
    expect(EmulatorInputButton.up.bitValue, 1 << EmulatorInputButton.up.index);
    expect(
      EmulatorInputButton.left.bitValue,
      1 << EmulatorInputButton.left.index,
    );
    expect(
      EmulatorInputButton.start.bitValue,
      1 << EmulatorInputButton.start.index,
    );

    final mask = EmulatorInputButton.maskFor({
      EmulatorInputButton.left,
      EmulatorInputButton.a,
      EmulatorInputButton.r,
    });

    expect(
      mask,
      (1 << EmulatorInputButton.left.index) |
          (1 << EmulatorInputButton.a.index) |
          (1 << EmulatorInputButton.r.index),
    );
    expect(EmulatorInputButton.maskFor({}), 0);
  });
}
