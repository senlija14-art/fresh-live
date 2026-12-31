
class RoomInvitation {
  final String id;
  final String roomId;
  final String inviterId;
  final String invitedUserId;
  final String status;
  final DateTime createdAt;
  final DateTime? expiresAt;

  const RoomInvitation({
    required this.id,
    required this.roomId,
    required this.inviterId,
    required this.invitedUserId,
    this.status = 'pending',
    required this.createdAt,
    this.expiresAt,
  });

  bool get isPending => status == 'pending';

  bool get isAccepted => status == 'accepted';

  bool get isDeclined => status == 'declined';

  bool get isExpired {
    return expiresAt != null &&
        DateTime.now().isAfter(expiresAt!);
  }

  factory RoomInvitation.fromMap(Map<String, dynamic> map) {
    return RoomInvitation(
      id: map['id']?.toString() ?? '',
      roomId: map['room_id']?.toString() ?? '',
      inviterId: map['inviter_id']?.toString() ?? '',
      invitedUserId: map['invited_user_id']?.toString() ?? '',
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
      'inviter_id': inviterId,
      'invited_user_id': invitedUserId,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'expires_at': expiresAt?.toIso8601String(),
    };
  }
}
