import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostixel/app/app.dart';
import 'package:nostixel/core/models/app_settings.dart';
import 'package:nostixel/features/settings/settings_content.dart';
import 'package:nostixel/features/settings/settings_page.dart';

void main() {
  testWidgets('Video controls update aspect, filter, and scanline settings', (
    tester,
  ) async {
    AppSettings? updated;
    await _pumpCategory(tester, SettingsCategory.video, (value) {
      updated = value;
    });

    await tester.tap(find.text('Stretch to screen'));
    expect(updated!.videoAspectMode, VideoAspectMode.stretch);
    await tester.tap(find.text('Smooth'));
    expect(updated!.pixelFilterMode, PixelFilterMode.smooth);
    expect(find.text('Scanlines'), findsOneWidget);
  });

  testWidgets('Audio controls update mute and expose volume', (tester) async {
    AppSettings? updated;
    await _pumpCategory(tester, SettingsCategory.audio, (value) {
      updated = value;
    });

    await tester.tap(find.text('Mute'));
    expect(updated!.audioMuted, isTrue);
    expect(find.byType(Slider), findsOneWidget);
    expect(find.text('Volume'), findsOneWidget);
    await tester.drag(find.byType(Slider), const Offset(-100, 0));
    expect(updated!.audioVolumePercent, lessThan(100));
  });

  testWidgets('Layout controls update handedness and expose size and opacity', (
    tester,
  ) async {
    AppSettings? updated;
    await _pumpCategory(tester, SettingsCategory.layouts, (value) {
      updated = value;
    });

    await tester.tap(find.text('Left-handed controls'));
    expect(updated!.leftHandedControls, isTrue);
    expect(find.text('Control size'), findsOneWidget);
    expect(find.text('Control opacity'), findsOneWidget);
    await tester.drag(find.byType(Slider).first, const Offset(50, 0));
    expect(updated!.controlScale, greaterThan(1));
  });

  testWidgets('Misc controls update automatic saving and show existing toggles', (
    tester,
  ) async {
    AppSettings? updated;
    await _pumpCategory(tester, SettingsCategory.misc, (value) {
      updated = value;
    });

    await tester.tap(find.text('Auto-save on close'));
    expect(updated!.autoSaveOnClose, isTrue);
    expect(find.text('Auto-load on launch'), findsOneWidget);
    expect(find.text('Enable cheats'), findsOneWidget);
    expect(find.text('Keep screen awake'), findsOneWidget);
    expect(find.text('Vibration feedback'), findsOneWidget);
    expect(find.text('Performance profile'), findsOneWidget);
  });

  testWidgets('About displays app version from the app-version provider', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith((ref) async => AppSettings.defaults()),
          appVersionProvider.overrideWith((ref) async => '2.4.1'),
        ],
        child: const MaterialApp(home: SettingsPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();

    expect(find.text('2.4.1'), findsOneWidget);
    expect(find.textContaining('mGBA'), findsOneWidget);
  });
}

Future<void> _pumpCategory(
  WidgetTester tester,
  SettingsCategory category,
  ValueChanged<AppSettings> onChanged,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: SettingsContent(
            settings: AppSettings.defaults(),
            category: category,
            appVersion: '2.4.1',
            onChanged: onChanged,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
