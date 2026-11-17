import 'package:flutter_test/flutter_test.dart';
import 'package:nostixel/core/models/app_settings.dart';

void main() {
  test('defaults preserve the documented game display and control setup', () {
    final settings = AppSettings.defaults();

    expect(settings.videoAspectMode, VideoAspectMode.original);
    expect(settings.pixelFilterMode, PixelFilterMode.sharp);
    expect(settings.showScanlines, isFalse);
    expect(settings.audioMuted, isFalse);
    expect(settings.audioVolumePercent, 100);
    expect(settings.controlScale, 1);
    expect(settings.controlOpacity, 1);
    expect(settings.leftHandedControls, isFalse);
    expect(settings.fastForwardMultiplier, 2);
    expect(settings.autoSaveOnClose, isFalse);
    expect(settings.autoLoadOnLaunch, isFalse);
    expect(settings.cheatsEnabled, isFalse);
  });

  test('rejects volume and control values outside supported bounds', () {
    final settings = AppSettings.defaults();

    expect(
      () => settings.copyWith(audioVolumePercent: 101),
      throwsArgumentError,
    );
    expect(
      () => settings.copyWith(controlScale: 0.5),
      throwsArgumentError,
    );
    expect(
      () => settings.copyWith(controlOpacity: 1.1),
      throwsArgumentError,
    );
  });

  test('legacy preference values survive while new keys use defaults', () {
    final settings = AppSettings.fromStorageValues({
      'keepScreenAwake': false,
      'enableVibration': false,
      'performanceProfile': true,
    });

    expect(settings.keepScreenAwake, isFalse);
    expect(settings.enableVibration, isFalse);
    expect(settings.performanceProfile, isTrue);
    expect(settings.videoAspectMode, VideoAspectMode.original);
    expect(settings.audioVolumePercent, 100);
    expect(settings.autoSaveOnClose, isFalse);
  });

  test('settings round-trip through storage values', () {
    final settings = AppSettings.defaults().copyWith(
      videoAspectMode: VideoAspectMode.stretch,
      pixelFilterMode: PixelFilterMode.smooth,
      showScanlines: true,
      audioMuted: true,
      audioVolumePercent: 42,
      controlScale: 1.2,
      controlOpacity: 0.5,
      leftHandedControls: true,
      fastForwardMultiplier: 8,
      autoSaveOnClose: true,
      autoLoadOnLaunch: true,
      cheatsEnabled: true,
    );

    expect(
      AppSettings.fromStorageValues(settings.toStorageValues()).toStorageValues(),
      settings.toStorageValues(),
    );
  });
}
