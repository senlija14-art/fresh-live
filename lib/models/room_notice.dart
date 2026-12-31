
class RoomNotice {
  final String id;
  final String roomId;
  final String authorId;
  final String title;
  final String content;
  final bool isPinned;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? expiresAt;

  const RoomNotice({
    required this.id,
    required this.roomId,
    required this.authorId,
    required this.title,
    required this.content,
    this.isPinned = false,
    this.isActive = true,
    required this.createdAt,
    this.expiresAt,
  });

  bool get isExpired {
    return expiresAt != null &&
        DateTime.now().isAfter(expiresAt!);
  }

  factory RoomNotice.fromMap(Map<String, dynamic> map) {
    return RoomNotice(
      id: map['id']?.toString() ?? '',
      roomId: map['room_id']?.toString() ?? '',
      authorId: map['author_id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      content: map['content']?.toString() ?? '',
      isPinned: map['is_pinned'] as bool? ?? false,
      isActive: map['is_active'] as bool? ?? true,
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
      'title': title,
      'content': content,
      'is_pinned': isPinned,
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
      'expires_at': expiresAt?.toIso8601String(),
    };
  }
}
