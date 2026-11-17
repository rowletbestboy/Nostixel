class GameCheat {
  const GameCheat({
    required this.id,
    required this.romIdentity,
    required this.name,
    required this.code,
    required this.enabled,
  });

  final String id;
  final String romIdentity;
  final String name;
  final String code;
  final bool enabled;
}
