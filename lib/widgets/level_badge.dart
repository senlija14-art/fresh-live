
import 'package:flutter/material.dart';

class LevelBadgePair extends StatelessWidget {
  final int sendingLevel;
  final int receivingLevel;

  const LevelBadgePair({
    super.key,
    required this.sendingLevel,
    required this.receivingLevel,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _LevelColumn(
            title: 'Sending Level',
            level: sendingLevel,
            sending: true,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _LevelColumn(
            title: 'Receiving Level',
            level: receivingLevel,
            sending: false,
          ),
        ),
      ],
    );
  }
}

class _LevelColumn extends StatelessWidget {
  final String title;
  final int level;
  final bool sending;

  const _LevelColumn({
    required this.title,
    required this.level,
    required this.sending,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: sending
                ? const Color(0xFFFFD45C)
                : const Color(0xFF65DFFF),
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 7),
        LevelBadge(
          level: level,
          sending: sending,
        ),
      ],
    );
  }
}

class LevelBadge extends StatelessWidget {
  final int level;
  final bool sending;

  const LevelBadge({
    super.key,
    required this.level,
    required this.sending,
  });

  static const List<Color> sendingColors = [
    Color(0xFFFFC400),
    Color(0xFFFF16B8),
    Color(0xFF244CFF),
    Color(0xFF00D9E8),
    Color(0xFF35D900),
    Color(0xFF9B00FF),
    Color(0xFFFF7900),
    Color(0xFF00C58A),
    Color(0xFFFF2424),
    Color(0xFFFFB000),
  ];

  static const List<Color> receivingColors = [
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

    final color = sending
        ? sendingColors[tier]
        : receivingColors[tier];

    final emblemColor = sending
        ? const Color(0xFFFFD45C)
        : const Color(0xFFBDEEFF);

    return SizedBox(
      width: double.infinity,
      height: 54,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 22,
            right: 0,
            top: 7,
            bottom: 5,
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: LinearGradient(
                  colors: [
                    color,
                    Color.lerp(color, Colors.black, 0.72)!,
                    color,
                  ],
                ),
                border: Border.all(
                  color: const Color(0xFFFFE9A0),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.75),
                    blurRadius: 9,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.only(
                  left: 25,
                  right: 3,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'LV $safeLevel',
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
          ),

          Positioned(
            left: 0,
            top: 0,
            child: SizedBox(
              width: 55,
              height: 54,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    Icons.military_tech_rounded,
                    size: 54,
                    color: emblemColor,
                    shadows: [
                      Shadow(
                        color: color,
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  Icon(
                    Icons.star_rounded,
                    size: 24,
                    color: color,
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
