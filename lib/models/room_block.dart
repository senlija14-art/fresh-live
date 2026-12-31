
class RoomBlock {
  final String id;
  final String roomId;
  final String userId;
  final String blockedBy;
  final String reason;
  final DateTime blockedAt;
  final DateTime? expiresAt;
  final bool isActive;

  const RoomBlock({
    required this.id,
    required this.roomId,
    required this.userId,
    required this.blockedBy,
    required this.reason,
    required this.blockedAt,
    this.expiresAt,
    this.isActive = true,
  });

  bool get isExpired =>
      expiresAt != null &&
      !expiresAt!.isAfter(DateTime.now());

  bool get isCurrentlyBlocked =>
      isActive && !isExpired;

  factory RoomBlock.fromMap(
    Map<String, dynamic> map,
  ) {
    return RoomBlock(
      id: (map['id'] ?? '').toString(),
      roomId: (map['room_id'] ?? '').toString(),
      userId: (map['user_id'] ?? '').toString(),
      blockedBy: (map['blocked_by'] ?? '').toString(),
      reason: (map['reason'] ?? '').toString(),
      blockedAt: DateTime.tryParse(
            (map['blocked_at'] ?? '').toString(),
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      expiresAt: DateTime.tryParse(
        (map['expires_at'] ?? '').toString(),
      ),
      isActive: map['is_active'] != false,
    );
  }
}
