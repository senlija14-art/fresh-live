
class ChatMessage {
  final String id;
  final String senderId;
  final String receiverId;
  final String content;
  final String messageType;
  final DateTime createdAt;
  final bool isRead;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.content,
    this.messageType = 'text',
    required this.createdAt,
    this.isRead = false,
  });

  factory ChatMessage.fromMap(
    Map<String, dynamic> map,
  ) {
    return ChatMessage(
      id: (map['id'] ?? '').toString(),
      senderId: (map['sender_id'] ?? '').toString(),
      receiverId: (map['receiver_id'] ?? '').toString(),
      content: (map['content'] ?? '').toString(),
      messageType: (map['message_type'] ?? 'text').toString(),
      createdAt: DateTime.tryParse(
            (map['created_at'] ?? '').toString(),
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      isRead: map['is_read'] == true,
    );
  }
}
