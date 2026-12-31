
class RoomBan {
  final String id;
  final String roomId;
  final String userId;
  final String bannedBy;
  final String reason;
  final DateTime bannedAt;
  final DateTime? expiresAt;
  final bool isActive;

  const RoomBan({
    required this.id,
    required this.roomId,
    required this.userId,
    required this.bannedBy,
    required this.reason,
    required this.bannedAt,
    this.expiresAt,
    this.isActive = true,
  });

  bool get isPermanent => expiresAt == null;

  bool get isExpired {
    return expiresAt != null &&
        DateTime.now().isAfter(expiresAt!);
  }

  bool get isCurrentlyBanned => isActive && !isExpired;

  factory RoomBan.fromMap(Map<String, dynamic> map) {
    return RoomBan(
      id: map['id']?.toString() ?? '',
      roomId: map['room_id']?.toString() ?? '',
      userId: map['user_id']?.toString() ?? '',
      bannedBy: map['banned_by']?.toString() ?? '',
      reason: map['reason']?.toString() ?? '',
      bannedAt: DateTime.tryParse(
            map['banned_at']?.toString() ?? '',
          ) ??
          DateTime.now(),
      expiresAt: map['expires_at'] == null
          ? null
          : DateTime.tryParse(map['expires_at'].toString()),
      isActive: map['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'room_id': roomId,
      'user_id': userId,
      'banned_by': bannedBy,
      'reason': reason,
      'banned_at': bannedAt.toIso8601String(),
      'expires_at': expiresAt?.toIso8601String(),
      'is_active': isActive,
    };
  }
}
