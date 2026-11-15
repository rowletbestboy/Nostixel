class GameEntry {
  const GameEntry({
    required this.id,
    required this.title,
    required this.developer,
    required this.fileName,
    this.romPath,
    this.romContentHash,
    this.romIdentity,
    required this.lastPlayed,
    required this.playTimeMinutes,
    required this.favorite,
    required this.coverAccent,
  });

  final String id;
  final String title;
  final String developer;
  final String fileName;
  final String? romPath;
  final String? romContentHash;
  final String? romIdentity;
  String? get saveIdentity => romIdentity ?? romPath;
  final DateTime lastPlayed;
  final int playTimeMinutes;
  final bool favorite;
  final int coverAccent;

  factory GameEntry.fromMap(Map<String, Object?> row) {
    return GameEntry(
      id: row['id'] as String,
      title: row['title'] as String,
      developer: row['developer'] as String,
      fileName: row['fileName'] as String,
      romPath: row['romPath'] as String?,
      romContentHash: row['romContentHash'] as String?,
      romIdentity: row['romIdentity'] as String?,
      lastPlayed: DateTime.parse(row['lastPlayed'] as String),
      playTimeMinutes: (row['playTimeMinutes'] as num).toInt(),
      favorite: (row['favorite'] as int) == 1,
      coverAccent: (row['coverAccent'] as int?) ?? 0xFFB794F4,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'title': title,
      'developer': developer,
      'fileName': fileName,
      'romPath': romPath,
      'romContentHash': romContentHash,
      'romIdentity': romIdentity,
      'lastPlayed': lastPlayed.toUtc().toIso8601String(),
      'playTimeMinutes': playTimeMinutes,
      'favorite': favorite ? 1 : 0,
      'coverAccent': coverAccent,
    };
  }
}
