
import 'package:flutter/material.dart';

class LevelBadge extends StatelessWidget {
  final int level;
  final bool compact;
  final double scale;

  const LevelBadge({
    super.key,
    required this.level,
    this.compact = false,
    this.scale = 1.0,
  });

  Color get _badgeColor {
    if (level <= 0) return const Color(0xFF8B929B);
    if (level <= 10) return const Color(0xFFB58A43);
    if (level <= 20) return const Color(0xFFCD8B54);
    if (level <= 30) return const Color(0xFFE36B79);
    if (level <= 40) return const Color(0xFFB65ACB);
    if (level <= 50) return const Color(0xFF7957D5);
    if (level <= 60) return const Color(0xFF3979D8);
    if (level <= 70) return const Color(0xFF28A6C5);
    if (level <= 80) return const Color(0xFF239B83);
    if (level <= 90) return const Color(0xFF398D50);
    return const Color(0xFFFFB52E);
  }

  Color get _lightColor {
    if (level <= 0) return const Color(0xFFE9ECEF);
    if (level <= 10) return const Color(0xFFFFE8B8);
    if (level <= 20) return const Color(0xFFFFE0C4);
    if (level <= 30) return const Color(0xFFFFDDE2);
    if (level <= 40) return const Color(0xFFF5D9FF);
    if (level <= 50) return const Color(0xFFE5DEFF);
    if (level <= 60) return const Color(0xFFDCE9FF);
    if (level <= 70) return const Color(0xFFD7F5FF);
    if (level <= 80) return const Color(0xFFD7F5E9);
    if (level <= 90) return const Color(0xFFDDF2D9);
    return const Color(0xFFFFEDBD);
  }

  @override
  Widget build(BuildContext context) {
    final safeLevel = level.clamp(0, 100);
    final color = _badgeColor;
    final light = _lightColor;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: (compact ? 6 : 9) * scale,
        vertical: (compact ? 3 : 5) * scale,
      ),
      decoration: BoxDecoration(
        color: light,
        borderRadius: BorderRadius.circular(30 * scale),
        border: Border.all(
          color: color.withValues(alpha: 0.75),
          width: 1 * scale,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.workspace_premium_rounded,
            color: color,
            size: (compact ? 13 : 17) * scale,
          ),
          SizedBox(width: 3 * scale),
          Text(
            'LV $safeLevel',
            style: TextStyle(
              color: color,
              fontSize: (compact ? 9 : 11) * scale,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }
}
