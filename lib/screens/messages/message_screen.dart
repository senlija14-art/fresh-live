
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_theme.dart';

class MessageScreen extends StatefulWidget {
  const MessageScreen({super.key});

  @override
  State<MessageScreen> createState() => _MessageScreenState();
}

class _MessageScreenState extends State<MessageScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _messages = [];

  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  Future<void> _loadMessages() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await Supabase.instance.client
          .from('chat_messages')
          .select()
          .order('created_at', ascending: false)
          .limit(100);

      if (!mounted) return;

      setState(() {
        _messages = List<Map<String, dynamic>>.from(result);
        _loading = false;
      });
    } on PostgrestException catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.message;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  String _messageText(Map<String, dynamic> message) {
    return (message['message'] ??
            message['content'] ??
            message['text'] ??
            '')
        .toString();
  }

  String _senderName(Map<String, dynamic> message) {
    return (message['sender_name'] ??
            message['display_name'] ??
            message['username'] ??
            'User')
        .toString();
  }

  String _dateText(Map<String, dynamic> message) {
    final value = message['created_at'];
    if (value == null) return '';

    final date = DateTime.tryParse(value.toString());
    if (date == null) return '';

    final local = date.toLocal();

    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year}  '
        '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'MESSAGE',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadMessages,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadMessages,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null) {
      return ListView(
        children: [
          const SizedBox(height: 100),
          const Icon(
            Icons.error_outline_rounded,
            size: 48,
            color: AppColors.error,
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              _error!,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: FilledButton(
              onPressed: _loadMessages,
              child: const Text('আবার চেষ্টা করো'),
            ),
          ),
        ],
      );
    }

    if (_messages.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 130),
          Icon(
            Icons.chat_bubble_outline_rounded,
            size: 58,
            color: AppColors.mutedText,
          ),
          SizedBox(height: 14),
          Center(
            child: Text(
              'এখনো কোনো মেসেজ নেই',
              style: TextStyle(
                color: AppColors.mutedText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(14),
      itemCount: _messages.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final message = _messages[index];
        final text = _messageText(message);
        final sender = _senderName(message);
        final date = _dateText(message);

        return Card(
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: AppColors.deepPurple,
              child: Icon(
                Icons.person_rounded,
                color: AppColors.gold,
              ),
            ),
            title: Text(
              sender,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (text.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(text),
                ],
                if (date.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Text(
                    date,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.mutedText,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
