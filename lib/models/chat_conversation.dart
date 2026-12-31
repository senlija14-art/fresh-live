
class ChatConversation {
  final String id;
  final String otherUserId;
  final String otherUserName;
  final String? otherUserPhoto;
  final String? lastMessage;
  final DateTime? lastMessageAt;
  final int unreadCount;

  const ChatConversation({
    required this.id,
    required this.otherUserId,
    required this.otherUserName,
    this.otherUserPhoto,
    this.lastMessage,
    this.lastMessageAt,
    this.unreadCount = 0,
  });

  factory ChatConversation.fromMap(
    Map<String, dynamic> map,
  ) {
    return ChatConversation(
      id: (map['id'] ?? '').toString(),
      otherUserId: (map['other_user_id'] ?? '').toString(),
      otherUserName: (map['other_user_name'] ?? '').toString(),
      otherUserPhoto: map['other_user_photo']?.toString(),
      lastMessage: map['last_message']?.toString(),
      lastMessageAt: DateTime.tryParse(
        (map['last_message_at'] ?? '').toString(),
      ),
      unreadCount:
          (map['unread_count'] as num?)?.toInt() ?? 0,
    );
  }
}
