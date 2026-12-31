
class RoomWarning {
  final String id;
  final String roomId;
  final String userId;
  final String issuedBy;
  final String reason;
  final String? description;
  final int warningLevel;
  final DateTime issuedAt;
  final DateTime? expiresAt;
  final bool isActive;

  const RoomWarning({
    required this.id,
    required this.roomId,
    required this.userId,
    required this.issuedBy,
    required this.reason,
    this.description,
    this.warningLevel = 1,
    required this.issuedAt,
    this.expiresAt,
    this.isActive = true,
  });

  bool get isExpired {
    return expiresAt != null &&
        DateTime.now().isAfter(expiresAt!);
  }

  factory RoomWarning.fromMap(Map<String, dynamic> map) {
    return RoomWarning(
      id: map['id']?.toString() ?? '',
      roomId: map['room_id']?.toString() ?? '',
      userId: map['user_id']?.toString() ?? '',
      issuedBy: map['issued_by']?.toString() ?? '',
      reason: map['reason']?.toString() ?? '',
      description: map['description']?.toString(),
      warningLevel:
          (map['warning_level'] as num?)?.toInt() ?? 1,
      issuedAt: DateTime.tryParse(
            map['issued_at']?.toString() ?? '',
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
      'issued_by': issuedBy,
      'reason': reason,
      'description': description,
      'warning_level': warningLevel,
      'issued_at': issuedAt.toIso8601String(),
      'expires_at': expiresAt?.toIso8601String(),
      'is_active': isActive,
    };
  }
}
