
class RoomMemberActivity {
  final String id;
  final String roomId;
  final String userId;
  final String activityType;
  final String description;
  final int? coinAmount;
  final DateTime createdAt;

  const RoomMemberActivity({
    required this.id,
    required this.roomId,
    required this.userId,
    required this.activityType,
    this.description = '',
    this.coinAmount,
    required this.createdAt,
  });

  factory RoomMemberActivity.fromMap(Map<String, dynamic> map) {
    return RoomMemberActivity(
      id: map['id']?.toString() ?? '',
      roomId: map['room_id']?.toString() ?? '',
      userId: map['user_id']?.toString() ?? '',
      activityType: map['activity_type']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      coinAmount: (map['coin_amount'] as num?)?.toInt(),
      createdAt: DateTime.tryParse(
            map['created_at']?.toString() ?? '',
          ) ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'room_id': roomId,
      'user_id': userId,
      'activity_type': activityType,
      'description': description,
      'coin_amount': coinAmount,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
