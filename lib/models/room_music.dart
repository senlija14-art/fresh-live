
class RoomMusic {
  final String id;
  final String roomId;
  final String addedBy;
  final String title;
  final String artist;
  final String audioUrl;
  final int durationSeconds;
  final int queuePosition;
  final DateTime addedAt;

  const RoomMusic({
    required this.id,
    required this.roomId,
    required this.addedBy,
    required this.title,
    this.artist = '',
    required this.audioUrl,
    this.durationSeconds = 0,
    this.queuePosition = 0,
    required this.addedAt,
  });

  String get formattedDuration {
    final minutes = durationSeconds ~/ 60;
    final seconds = durationSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  factory RoomMusic.fromMap(Map<String, dynamic> map) {
    return RoomMusic(
      id: map['id']?.toString() ?? '',
      roomId: map['room_id']?.toString() ?? '',
      addedBy: map['added_by']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      artist: map['artist']?.toString() ?? '',
      audioUrl: map['audio_url']?.toString() ?? '',
      durationSeconds:
          (map['duration_seconds'] as num?)?.toInt() ?? 0,
      queuePosition:
          (map['queue_position'] as num?)?.toInt() ?? 0,
      addedAt: DateTime.tryParse(
            map['added_at']?.toString() ?? '',
          ) ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'room_id': roomId,
      'added_by': addedBy,
      'title': title,
      'artist': artist,
      'audio_url': audioUrl,
      'duration_seconds': durationSeconds,
      'queue_position': queuePosition,
      'added_at': addedAt.toIso8601String(),
    };
  }
}
