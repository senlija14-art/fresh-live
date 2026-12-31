
import 'package:flutter/material.dart';

class RoomBottomActionBar extends StatelessWidget {
  final VoidCallback onGift;
  final VoidCallback onChat;
  final VoidCallback onMembers;
  final VoidCallback onShare;
  final VoidCallback onMore;

  const RoomBottomActionBar({
    super.key,
    required this.onGift,
    required this.onChat,
    required this.onMembers,
    required this.onShare,
    required this.onMore,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 9,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFF24152F),
        border: Border(
          top: BorderSide(color: Colors.white12),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _item(Icons.card_giftcard, 'Gift', onGift),
          _item(Icons.chat_bubble_outline, 'Chat', onChat),
          _item(Icons.people_outline, 'Members', onMembers),
          _item(Icons.share_outlined, 'Share', onShare),
          _item(Icons.more_horiz, 'More', onMore),
        ],
      ),
    );
  }

  Widget _item(
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 3,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: const Color(0xFFFFD45C),
              size: 23,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
