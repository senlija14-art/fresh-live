
import 'package:flutter/material.dart';

enum LevelBadgeType {
  main,
  sending,
  receiving,
}

class LevelBadge extends StatelessWidget {
  final int level;
  final LevelBadgeType type;

  const LevelBadge({
    super.key,
    required this.level,
    this.type = LevelBadgeType.main,
  });

  Color get badgeColor {
    switch (type) {
      case LevelBadgeType.main:
        return const Color(0xFFFFB52E);
      case LevelBadgeType.sending:
        return const Color(0xFFFF4F91);
      case LevelBadgeType.receiving:
        return const Color(0xFF39A9FF);
    }
  }

  IconData get badgeIcon {
    switch (type) {
      case LevelBadgeType.main:
        return Icons.workspace_premium;
      case LevelBadgeType.sending:
        return Icons.card_giftcard;
      case LevelBadgeType.receiving:
        return Icons.redeem;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 7,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            badgeColor,
            badgeColor.withValues(alpha: 0.65),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.35),
          width: 0.7,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            badgeIcon,
            size: 11,
            color: Colors.white,
          ),
          const SizedBox(width: 3),
          Text(
            'LV $level',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
