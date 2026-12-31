
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/chat_message.dart';

class ChatService {
  ChatService._();

  static final ChatService instance = ChatService._();

  SupabaseClient get _db => Supabase.instance.client;

  Future<List<ChatMessage>> getMessages(
    String otherUserId,
  ) async {
    final user = _db.auth.currentUser;
    if (user == null) throw Exception('Please login first');

    final result = await _db
        .from('chat_messages')
        .select()
        .or(
          'and(sender_id.eq.${user.id},receiver_id.eq.$otherUserId),'
          'and(sender_id.eq.$otherUserId,receiver_id.eq.${user.id})',
        )
        .order('created_at');

    return result
        .map((item) => ChatMessage.fromMap(item))
        .toList();
  }

  Future<void> sendMessage({
    required String receiverId,
    required String content,
  }) async {
    final user = _db.auth.currentUser;
    if (user == null) throw Exception('Please login first');

    if (content.trim().isEmpty) {
      throw Exception('Message cannot be empty');
    }

    await _db.from('chat_messages').insert({
      'sender_id': user.id,
      'receiver_id': receiverId,
      'content': content.trim(),
      'message_type': 'text',
      'is_read': false,
    });
  }

  Future<void> markMessagesAsRead(
    String senderId,
  ) async {
    final user = _db.auth.currentUser;
    if (user == null) throw Exception('Please login first');

    await _db
        .from('chat_messages')
        .update({'is_read': true})
        .eq('sender_id', senderId)
        .eq('receiver_id', user.id)
        .eq('is_read', false);
  }
}
