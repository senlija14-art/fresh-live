
import 'package:flutter/material.dart';

class RoomMessageInput extends StatefulWidget {
  final ValueChanged<String> onSend;
  final VoidCallback? onEmojiTap;
  final bool enabled;
  final String hintText;

  const RoomMessageInput({
    super.key,
    required this.onSend,
    this.onEmojiTap,
    this.enabled = true,
    this.hintText = 'Write a message...',
  });

  @override
  State<RoomMessageInput> createState() =>
      _RoomMessageInputState();
}

class _RoomMessageInputState extends State<RoomMessageInput> {
  final TextEditingController _controller =
      TextEditingController();

  void _sendMessage() {
    final message = _controller.text.trim();

    if (!widget.enabled || message.isEmpty) return;

    widget.onSend(message);
    _controller.clear();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFFFD45C);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 8,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF24152F),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: widget.enabled
                ? widget.onEmojiTap
                : null,
            icon: const Icon(
              Icons.emoji_emotions_outlined,
              color: gold,
            ),
          ),
          Expanded(
            child: TextField(
              controller: _controller,
              enabled: widget.enabled,
              minLines: 1,
              maxLines: 3,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
              ),
              decoration: InputDecoration(
                hintText: widget.hintText,
                hintStyle: const TextStyle(
                  color: Colors.white54,
                  fontSize: 12,
                ),
                border: InputBorder.none,
                isDense: true,
              ),
              onSubmitted: (_) => _sendMessage(),
            ),
          ),
          IconButton(
            onPressed: widget.enabled
                ? _sendMessage
                : null,
            icon: const Icon(
              Icons.send_rounded,
              color: gold,
            ),
          ),
        ],
      ),
    );
  }
}
