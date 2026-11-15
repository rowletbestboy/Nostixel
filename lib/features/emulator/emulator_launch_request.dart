class EmulatorLaunchRequest {
  const EmulatorLaunchRequest({
    required this.romPath,
    required this.romIdentity,
    required this.title,
  });

  final String romPath;
  final String romIdentity;
  final String title;
}
