
class RoomMemberLevel {
  final String roomId;
  final String userId;
  final int level;
  final int experiencePoints;
  final int totalGiftCoins;
  final int visitCount;
  final DateTime updatedAt;

  const RoomMemberLevel({
    required this.roomId,
    required this.userId,
    this.level = 0,
    this.experiencePoints = 0,
    this.totalGiftCoins = 0,
    this.visitCount = 0,
    required this.updatedAt,
  });

  factory RoomMemberLevel.fromMap(Map<String, dynamic> map) {
    return RoomMemberLevel(
      roomId: map['room_id']?.toString() ?? '',
      userId: map['user_id']?.toString() ?? '',
      level: (map['level'] as num?)?.toInt() ?? 0,
      experiencePoints:
          (map['experience_points'] as num?)?.toInt() ?? 0,
      totalGiftCoins:
          (map['total_gift_coins'] as num?)?.toInt() ?? 0,
      visitCount: (map['visit_count'] as num?)?.toInt() ?? 0,
      updatedAt: DateTime.tryParse(
            map['updated_at']?.toString() ?? '',
          ) ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'room_id': roomId,
      'user_id': userId,
      'level': level,
      'experience_points': experiencePoints,
      'total_gift_coins': totalGiftCoins,
      'visit_count': visitCount,
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
