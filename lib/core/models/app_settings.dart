class AppSettings {
  const AppSettings({
    required this.keepScreenAwake,
    required this.enableVibration,
    required this.performanceProfile,
  });

  final bool keepScreenAwake;
  final bool enableVibration;
  final bool performanceProfile;

  factory AppSettings.defaults() => const AppSettings(
    keepScreenAwake: true,
    enableVibration: true,
    performanceProfile: false,
  );

  AppSettings copyWith({
    bool? keepScreenAwake,
    bool? enableVibration,
    bool? performanceProfile,
  }) {
    return AppSettings(
      keepScreenAwake: keepScreenAwake ?? this.keepScreenAwake,
      enableVibration: enableVibration ?? this.enableVibration,
      performanceProfile: performanceProfile ?? this.performanceProfile,
    );
  }
}
