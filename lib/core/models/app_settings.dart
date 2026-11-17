enum VideoAspectMode { original, stretch }

enum PixelFilterMode { sharp, smooth }

enum SettingsCategory { video, audio, layouts, misc, about }

class AppSettings {
  AppSettings({
    required this.keepScreenAwake,
    required this.enableVibration,
    required this.performanceProfile,
    required this.videoAspectMode,
    required this.pixelFilterMode,
    required this.showScanlines,
    required this.audioMuted,
    required this.audioVolumePercent,
    required this.controlScale,
    required this.controlOpacity,
    required this.leftHandedControls,
    required this.fastForwardMultiplier,
    required this.autoSaveOnClose,
    required this.autoLoadOnLaunch,
    required this.cheatsEnabled,
  }) {
    if (audioVolumePercent < 0 || audioVolumePercent > 100) {
      throw ArgumentError.value(
        audioVolumePercent,
        'audioVolumePercent',
        'Must be between 0 and 100.',
      );
    }
    if (!controlScale.isFinite || controlScale < 0.75 || controlScale > 1.25) {
      throw ArgumentError.value(
        controlScale,
        'controlScale',
        'Must be between 0.75 and 1.25.',
      );
    }
    if (!controlOpacity.isFinite ||
        controlOpacity < 0.25 ||
        controlOpacity > 1) {
      throw ArgumentError.value(
        controlOpacity,
        'controlOpacity',
        'Must be between 0.25 and 1.',
      );
    }
    if (![2, 3, 4, 8].contains(fastForwardMultiplier)) {
      throw ArgumentError.value(
        fastForwardMultiplier,
        'fastForwardMultiplier',
        'Must be 2, 3, 4, or 8',
      );
    }
  }

  final bool keepScreenAwake;
  final bool enableVibration;
  final bool performanceProfile;
  final VideoAspectMode videoAspectMode;
  final PixelFilterMode pixelFilterMode;
  final bool showScanlines;
  final bool audioMuted;
  final int audioVolumePercent;
  final double controlScale;
  final double controlOpacity;
  final bool leftHandedControls;
  final int fastForwardMultiplier;
  final bool autoSaveOnClose;
  final bool autoLoadOnLaunch;
  final bool cheatsEnabled;

  factory AppSettings.defaults() => AppSettings(
    keepScreenAwake: true,
    enableVibration: true,
    performanceProfile: false,
    videoAspectMode: VideoAspectMode.original,
    pixelFilterMode: PixelFilterMode.sharp,
    showScanlines: false,
    audioMuted: false,
    audioVolumePercent: 100,
    controlScale: 1,
    controlOpacity: 1,
    leftHandedControls: false,
    fastForwardMultiplier: 2,
    autoSaveOnClose: false,
    autoLoadOnLaunch: false,
    cheatsEnabled: false,
  );

  factory AppSettings.fromStorageValues(Map<String, Object?> values) {
    final defaults = AppSettings.defaults();
    return AppSettings(
      keepScreenAwake: _readValue(
        values,
        'keepScreenAwake',
        defaults.keepScreenAwake,
      ),
      enableVibration: _readValue(
        values,
        'enableVibration',
        defaults.enableVibration,
      ),
      performanceProfile: _readValue(
        values,
        'performanceProfile',
        defaults.performanceProfile,
      ),
      videoAspectMode: _readEnum(
        values,
        'videoAspectMode',
        VideoAspectMode.values,
        defaults.videoAspectMode,
      ),
      pixelFilterMode: _readEnum(
        values,
        'pixelFilterMode',
        PixelFilterMode.values,
        defaults.pixelFilterMode,
      ),
      showScanlines: _readValue(
        values,
        'showScanlines',
        defaults.showScanlines,
      ),
      audioMuted: _readValue(values, 'audioMuted', defaults.audioMuted),
      audioVolumePercent: _readValue(
        values,
        'audioVolumePercent',
        defaults.audioVolumePercent,
      ),
      controlScale: _readValue(values, 'controlScale', defaults.controlScale),
      controlOpacity: _readValue(
        values,
        'controlOpacity',
        defaults.controlOpacity,
      ),
      leftHandedControls: _readValue(
        values,
        'leftHandedControls',
        defaults.leftHandedControls,
      ),
      fastForwardMultiplier: _readValue(
        values,
        'fastForwardMultiplier',
        defaults.fastForwardMultiplier,
      ),
      autoSaveOnClose: _readValue(
        values,
        'autoSaveOnClose',
        defaults.autoSaveOnClose,
      ),
      autoLoadOnLaunch: _readValue(
        values,
        'autoLoadOnLaunch',
        defaults.autoLoadOnLaunch,
      ),
      cheatsEnabled: _readValue(
        values,
        'cheatsEnabled',
        defaults.cheatsEnabled,
      ),
    );
  }

  Map<String, Object?> toStorageValues() => {
    'keepScreenAwake': keepScreenAwake,
    'enableVibration': enableVibration,
    'performanceProfile': performanceProfile,
    'videoAspectMode': videoAspectMode.name,
    'pixelFilterMode': pixelFilterMode.name,
    'showScanlines': showScanlines,
    'audioMuted': audioMuted,
    'audioVolumePercent': audioVolumePercent,
    'controlScale': controlScale,
    'controlOpacity': controlOpacity,
    'leftHandedControls': leftHandedControls,
    'fastForwardMultiplier': fastForwardMultiplier,
    'autoSaveOnClose': autoSaveOnClose,
    'autoLoadOnLaunch': autoLoadOnLaunch,
    'cheatsEnabled': cheatsEnabled,
  };

  AppSettings copyWith({
    bool? keepScreenAwake,
    bool? enableVibration,
    bool? performanceProfile,
    VideoAspectMode? videoAspectMode,
    PixelFilterMode? pixelFilterMode,
    bool? showScanlines,
    bool? audioMuted,
    int? audioVolumePercent,
    double? controlScale,
    double? controlOpacity,
    bool? leftHandedControls,
    int? fastForwardMultiplier,
    bool? autoSaveOnClose,
    bool? autoLoadOnLaunch,
    bool? cheatsEnabled,
  }) {
    return AppSettings(
      keepScreenAwake: keepScreenAwake ?? this.keepScreenAwake,
      enableVibration: enableVibration ?? this.enableVibration,
      performanceProfile: performanceProfile ?? this.performanceProfile,
      videoAspectMode: videoAspectMode ?? this.videoAspectMode,
      pixelFilterMode: pixelFilterMode ?? this.pixelFilterMode,
      showScanlines: showScanlines ?? this.showScanlines,
      audioMuted: audioMuted ?? this.audioMuted,
      audioVolumePercent: audioVolumePercent ?? this.audioVolumePercent,
      controlScale: controlScale ?? this.controlScale,
      controlOpacity: controlOpacity ?? this.controlOpacity,
      leftHandedControls: leftHandedControls ?? this.leftHandedControls,
      fastForwardMultiplier:
          fastForwardMultiplier ?? this.fastForwardMultiplier,
      autoSaveOnClose: autoSaveOnClose ?? this.autoSaveOnClose,
      autoLoadOnLaunch: autoLoadOnLaunch ?? this.autoLoadOnLaunch,
      cheatsEnabled: cheatsEnabled ?? this.cheatsEnabled,
    );
  }
}

T _readValue<T>(Map<String, Object?> values, String key, T fallback) {
  final value = values[key];
  if (value == null) return fallback;
  if (value is T) return value as T;
  throw FormatException('Stored setting "$key" must be a $T.');
}

T _readEnum<T extends Enum>(
  Map<String, Object?> values,
  String key,
  List<T> options,
  T fallback,
) {
  final value = values[key];
  if (value == null) return fallback;
  if (value is! String) {
    throw FormatException('Stored setting "$key" must be a String.');
  }
  for (final option in options) {
    if (option.name == value) return option;
  }
  throw FormatException('Stored setting "$key" has unknown value "$value".');
}
