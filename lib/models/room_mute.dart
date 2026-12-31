
class RoomMute {
  final String id;
  final String roomId;
  final String userId;
  final String mutedBy;
  final String? reason;
  final DateTime mutedAt;
  final DateTime? expiresAt;
  final bool isActive;

  const RoomMute({
    required this.id,
    required this.roomId,
    required this.userId,
    required this.mutedBy,
    this.reason,
    required this.mutedAt,
    this.expiresAt,
    this.isActive = true,
  });

  bool get isExpired =>
      expiresAt != null &&
      !expiresAt!.isAfter(DateTime.now());

  bool get isCurrentlyMuted =>
      isActive && !isExpired;

  factory RoomMute.fromMap(
    Map<String, dynamic> map,
  ) {
    return RoomMute(
      id: (map['id'] ?? '').toString(),
      roomId: (map['room_id'] ?? '').toString(),
      userId: (map['user_id'] ?? '').toString(),
      mutedBy: (map['muted_by'] ?? '').toString(),
      reason: map['reason']?.toString(),
      mutedAt: DateTime.tryParse(
            (map['muted_at'] ?? '').toString(),
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      expiresAt: DateTime.tryParse(
        (map['expires_at'] ?? '').toString(),
      ),
      isActive: map['is_active'] != false,
    );
  }
}
