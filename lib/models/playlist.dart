class Playlist {
  const Playlist({
    required this.id,
    required this.name,
    required this.createdAt,
    this.trackCount = 0,
  });

  final int id;
  final String name;
  final DateTime createdAt;
  final int trackCount;

  factory Playlist.fromDbMap(Map<String, Object?> map) {
    return Playlist(
      id: map['id'] as int,
      name: map['name'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      trackCount: (map['track_count'] as int?) ?? 0,
    );
  }
}
