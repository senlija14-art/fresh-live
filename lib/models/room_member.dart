
class RoomMember {
  final String id;
  final String roomId;
  final String userId;
  final String userName;
  final String? userPhoto;
  final String role;
  final DateTime joinedAt;
  final bool isMuted;

  const RoomMember({
    required this.id,
    required this.roomId,
    required this.userId,
    required this.userName,
    this.userPhoto,
    this.role = 'audience',
    required this.joinedAt,
    this.isMuted = false,
  });

  bool get isHost => role == 'host';

  factory RoomMember.fromMap(Map<String, dynamic> map) {
    return RoomMember(
      id: (map['id'] ?? map['user_id'] ?? '').toString(),
      roomId: (map['room_id'] ?? '').toString(),
      userId: (map['user_id'] ?? '').toString(),
      userName: (map['user_name'] ?? map['display_name'] ?? 'User')
          .toString(),
      userPhoto: map['user_photo']?.toString() ??
          map['photo_url']?.toString(),
      role: (map['role'] ?? 'audience').toString(),
      joinedAt: DateTime.tryParse(
            (map['joined_at'] ?? map['last_seen'] ?? '').toString(),
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      isMuted: map['is_muted'] == true,
    );
  }
}
