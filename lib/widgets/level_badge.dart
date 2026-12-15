
import 'package:flutter/material.dart';

class LevelBadge extends StatelessWidget {
  final int level;
  final double height;
  final bool compact;

  const LevelBadge({
    super.key,
    required this.level,
    this.height = 28,
    this.compact = false,
  });

  static const List<Color> _levelColors = [
    Color(0xFFFFC857), // 1-10 Gold
    Color(0xFFFF5FA2), // 11-20 Pink
    Color(0xFF3978FF), // 21-30 Blue
    Color(0xFF21C8E8), // 31-40 Cyan
    Color(0xFF20B86B), // 41-50 Green
    Color(0xFF9855E8), // 51-60 Purple
    Color(0xFFFF9B35), // 61-70 Orange
    Color(0xFFB8C4D8), // 71-80 Silver
    Color(0xFFFF6845), // 81-90 Orange Red
    Color(0xFFE60026), // 91-100 Red
  ];

  Color get _levelColor {
    final safeLevel = level.clamp(1, 100);
    final colorIndex = (safeLevel - 1) ~/ 10;
    return _levelColors[colorIndex];
  }

  @override
  Widget build(BuildContext context) {
    final safeLevel = level.clamp(1, 100);
    final color = _levelColor;

    return Container(
      height: height,
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 5 : 9,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withValues(alpha: 0.95),
            color.withValues(alpha: 0.65),
            color.withValues(alpha: 0.95),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(height * 0.28),
        border: Border.all(
          color: const Color(0xFFFFD76A),
          width: 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.35),
            blurRadius: 5,
            spreadRadius: 0.5,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.keyboard_double_arrow_left,
            size: height * 0.62,
            color: Colors.white,
          ),
          SizedBox(width: compact ? 1 : 3),
          Text(
            'LV $safeLevel',
            style: TextStyle(
              color: Colors.white,
              fontSize: height * (compact ? 0.40 : 0.44),
              fontWeight: FontWeight.w900,
              letterSpacing: 0.3,
              shadows: const [
                Shadow(
                  color: Colors.black54,
                  blurRadius: 3,
                  offset: Offset(1, 1),
                ),
              ],
            ),
          ),
          SizedBox(width: compact ? 1 : 3),
          Icon(
            Icons.keyboard_double_arrow_right,
            size: height * 0.62,
            color: Colors.white,
          ),
        ],
      ),
    );
  }
}
