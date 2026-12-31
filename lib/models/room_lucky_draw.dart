
class RoomLuckyDraw {
  final String id;
  final String roomId;
  final String creatorId;
  final String title;
  final String prizeName;
  final int winnerCount;
  final List<String> participantIds;
  final List<String> winnerIds;
  final String status;
  final DateTime createdAt;
  final DateTime? drawAt;

  const RoomLuckyDraw({
    required this.id,
    required this.roomId,
    required this.creatorId,
    required this.title,
    required this.prizeName,
    this.winnerCount = 1,
    this.participantIds = const [],
    this.winnerIds = const [],
    this.status = 'pending',
    required this.createdAt,
    this.drawAt,
  });

  bool get isPending => status == 'pending';

  bool get isCompleted => status == 'completed';

  int get participantCount => participantIds.length;

  factory RoomLuckyDraw.fromMap(Map<String, dynamic> map) {
    return RoomLuckyDraw(
      id: map['id']?.toString() ?? '',
      roomId: map['room_id']?.toString() ?? '',
      creatorId: map['creator_id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      prizeName: map['prize_name']?.toString() ?? '',
      winnerCount: (map['winner_count'] as num?)?.toInt() ?? 1,
      participantIds:
          (map['participant_ids'] as List? ?? [])
              .map((item) => item.toString())
              .toList(),
      winnerIds: (map['winner_ids'] as List? ?? [])
          .map((item) => item.toString())
          .toList(),
      status: map['status']?.toString() ?? 'pending',
      createdAt: DateTime.tryParse(
            map['created_at']?.toString() ?? '',
          ) ??
          DateTime.now(),
      drawAt: map['draw_at'] == null
          ? null
          : DateTime.tryParse(map['draw_at'].toString()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'room_id': roomId,
      'creator_id': creatorId,
      'title': title,
      'prize_name': prizeName,
      'winner_count': winnerCount,
      'participant_ids': participantIds,
      'winner_ids': winnerIds,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'draw_at': drawAt?.toIso8601String(),
    };
  }
}
