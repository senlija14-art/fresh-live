
class RoomTreasureChest {
  final String id;
  final String roomId;
  final String creatorId;
  final String title;
  final int totalCoins;
  final int winnerCount;
  final int remainingCoins;
  final List<String> participantIds;
  final List<String> winnerIds;
  final String status;
  final DateTime createdAt;
  final DateTime? expiresAt;

  const RoomTreasureChest({
    required this.id,
    required this.roomId,
    required this.creatorId,
    required this.title,
    required this.totalCoins,
    this.winnerCount = 1,
    required this.remainingCoins,
    this.participantIds = const [],
    this.winnerIds = const [],
    this.status = 'pending',
    required this.createdAt,
    this.expiresAt,
  });

  bool get isPending => status == 'pending';

  bool get isOpened => status == 'opened';

  bool get isExpired {
    return expiresAt != null &&
        DateTime.now().isAfter(expiresAt!);
  }

  int get participantCount => participantIds.length;

  factory RoomTreasureChest.fromMap(Map<String, dynamic> map) {
    return RoomTreasureChest(
      id: map['id']?.toString() ?? '',
      roomId: map['room_id']?.toString() ?? '',
      creatorId: map['creator_id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      totalCoins: (map['total_coins'] as num?)?.toInt() ?? 0,
      winnerCount: (map['winner_count'] as num?)?.toInt() ?? 1,
      remainingCoins:
          (map['remaining_coins'] as num?)?.toInt() ?? 0,
      participantIds: (map['participant_ids'] as List? ?? [])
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
      expiresAt: map['expires_at'] == null
          ? null
          : DateTime.tryParse(map['expires_at'].toString()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'room_id': roomId,
      'creator_id': creatorId,
      'title': title,
      'total_coins': totalCoins,
      'winner_count': winnerCount,
      'remaining_coins': remainingCoins,
      'participant_ids': participantIds,
      'winner_ids': winnerIds,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'expires_at': expiresAt?.toIso8601String(),
    };
  }
}
