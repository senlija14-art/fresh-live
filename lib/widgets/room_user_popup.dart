
import 'package:flutter/material.dart';

class RoomUserPopup extends StatelessWidget {
  final String userName;
  final String publicId;
  final String? photoUrl;
  final int level;
  final String role;
  final bool isVip;
  final VoidCallback? onProfileTap;
  final VoidCallback? onFollowTap;
  final VoidCallback? onMessageTap;
  final VoidCallback? onGiftTap;

  const RoomUserPopup({
    super.key,
    required this.userName,
    required this.publicId,
    this.photoUrl,
    this.level = 0,
    this.role = 'Member',
    this.isVip = false,
    this.onProfileTap,
    this.onFollowTap,
    this.onMessageTap,
    this.onGiftTap,
  });

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFFFD45C);

    return Container(
      width: 290,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF24152F),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: gold.withValues(alpha: 0.7)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 38,
            backgroundColor: const Color(0xFF603A91),
            backgroundImage:
                photoUrl != null && photoUrl!.isNotEmpty
                    ? NetworkImage(photoUrl!)
                    : null,
            child: photoUrl == null || photoUrl!.isEmpty
                ? const Icon(
                    Icons.person,
                    color: Colors.white,
                    size: 38,
                  )
                : null,
          ),
          const SizedBox(height: 10),
          Text(
            userName,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'ID: $publicId',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 7,
            children: [
              _tag('LV $level', gold),
              _tag(role, Colors.lightBlueAccent),
              if (isVip) _tag('VIP', gold),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _action(
                Icons.person,
                'Profile',
                onProfileTap,
              ),
              _action(
                Icons.person_add_alt_1,
                'Follow',
                onFollowTap,
              ),
              _action(
                Icons.message,
                'Message',
                onMessageTap,
              ),
              _action(
                Icons.card_giftcard,
                'Gift',
                onGiftTap,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _action(
    IconData icon,
    String label,
    VoidCallback? onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 105,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon, color: const Color(0xFFFFD45C)),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
