
import 'package:flutter/material.dart';

enum LevelBadgeType {
  sending,
  receiving,
}

class LevelBadge extends StatelessWidget {
  final int level;
  final LevelBadgeType type;
  final double width;

  const LevelBadge({
    super.key,
    required this.level,
    required this.type,
    this.width = 155,
  });

  static const List<Color> _sendingColors = [
    Color(0xFFFFC400),
    Color(0xFFFF00B8),
    Color(0xFF244CFF),
    Color(0xFF00D9E8),
    Color(0xFF35D900),
    Color(0xFF9B00FF),
    Color(0xFFFF7900),
    Color(0xFF00C58A),
    Color(0xFFFF2424),
    Color(0xFFFFB000),
  ];

  static const List<Color> _receivingColors = [
    Color(0xFF00BFFF),
    Color(0xFF247BFF),
    Color(0xFF8B45FF),
    Color(0xFF00D9D0),
    Color(0xFF38C879),
    Color(0xFFE34BFF),
    Color(0xFF388BFF),
    Color(0xFF00B9A6),
    Color(0xFFFF4545),
    Color(0xFF16CFFF),
  ];

  @override
  Widget build(BuildContext context) {
    final safeLevel = level.clamp(0, 100);
    final tier = safeLevel == 0 ? 0 : (safeLevel - 1) ~/ 10;

    final color = type == LevelBadgeType.sending
        ? _sendingColors[tier]
        : _receivingColors[tier];

    final emblemColor = type == LevelBadgeType.sending
        ? const Color(0xFFFFD45C)
        : const Color(0xFFBDEEFF);

    return SizedBox(
      width: width,
      height: 55,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 24,
            right: 0,
            top: 7,
            bottom: 5,
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: LinearGradient(
                  colors: [
                    color.withValues(alpha: 0.95),
                    Color.lerp(color, Colors.black, 0.65)!,
                    color.withValues(alpha: 0.85),
                  ],
                ),
                border: Border.all(
                  color: const Color(0xFFFFE9A0),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.8),
                    blurRadius: 9,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.only(left: 27, right: 5),
                child: Text(
                  'LV $safeLevel',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                    shadows: [
                      Shadow(
                        color: Colors.black,
                        blurRadius: 4,
                        offset: Offset(1, 2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          Positioned(
            left: 0,
            top: 0,
            child: SizedBox(
              width: 57,
              height: 55,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    Icons.military_tech_rounded,
                    size: 55,
                    color: emblemColor,
                    shadows: [
                      Shadow(
                        color: color,
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  Positioned(
                    top: 13,
                    child: Icon(
                      Icons.star_rounded,
                      size: 25,
                      color: color,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
