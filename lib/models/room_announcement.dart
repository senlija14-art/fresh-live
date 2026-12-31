
class RoomAnnouncement {
  final String id;
  final String roomId;
  final String authorId;
  final String authorName;
  final String message;
  final bool isPinned;
  final DateTime createdAt;
  final DateTime? expiresAt;

  const RoomAnnouncement({
    required this.id,
    required this.roomId,
    required this.authorId,
    required this.authorName,
    required this.message,
    this.isPinned = false,
    required this.createdAt,
    this.expiresAt,
  });

  bool get isExpired {
    return expiresAt != null &&
        DateTime.now().isAfter(expiresAt!);
  }

  factory RoomAnnouncement.fromMap(Map<String, dynamic> map) {
    return RoomAnnouncement(
      id: map['id']?.toString() ?? '',
      roomId: map['room_id']?.toString() ?? '',
      authorId: map['author_id']?.toString() ?? '',
      authorName: map['author_name']?.toString() ?? '',
      message: map['message']?.toString() ?? '',
      isPinned: map['is_pinned'] as bool? ?? false,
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
      'author_id': authorId,
      'author_name': authorName,
      'message': message,
      'is_pinned': isPinned,
      'created_at': createdAt.toIso8601String(),
      'expires_at': expiresAt?.toIso8601String(),
    };
  }
}
