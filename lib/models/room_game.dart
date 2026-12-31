
class RoomGame {
  final String id;
  final String roomId;
  final String gameName;
  final String gameType;
  final String status;
  final String hostId;
  final int participantCount;
  final DateTime createdAt;
  final DateTime? startedAt;
  final DateTime? endedAt;

  const RoomGame({
    required this.id,
    required this.roomId,
    required this.gameName,
    required this.gameType,
    this.status = 'waiting',
    required this.hostId,
    this.participantCount = 0,
    required this.createdAt,
    this.startedAt,
    this.endedAt,
  });

  bool get isWaiting => status == 'waiting';

  bool get isRunning => status == 'running';

  bool get isFinished => status == 'finished';

  factory RoomGame.fromMap(Map<String, dynamic> map) {
    return RoomGame(
      id: map['id']?.toString() ?? '',
      roomId: map['room_id']?.toString() ?? '',
      gameName: map['game_name']?.toString() ?? '',
      gameType: map['game_type']?.toString() ?? '',
      status: map['status']?.toString() ?? 'waiting',
      hostId: map['host_id']?.toString() ?? '',
      participantCount:
          (map['participant_count'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(
            map['created_at']?.toString() ?? '',
          ) ??
          DateTime.now(),
      startedAt: map['started_at'] == null
          ? null
          : DateTime.tryParse(map['started_at'].toString()),
      endedAt: map['ended_at'] == null
          ? null
          : DateTime.tryParse(map['ended_at'].toString()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'room_id': roomId,
      'game_name': gameName,
      'game_type': gameType,
      'status': status,
      'host_id': hostId,
      'participant_count': participantCount,
      'created_at': createdAt.toIso8601String(),
      'started_at': startedAt?.toIso8601String(),
      'ended_at': endedAt?.toIso8601String(),
    };
  }
}
