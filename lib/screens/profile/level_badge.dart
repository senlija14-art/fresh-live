
import 'package:flutter/material.dart';

enum LevelBadgeType {
  level,
  vip,
  sending,
  receiving,
}

class LevelBadge extends StatelessWidget {
  final int level;
  final LevelBadgeType type;
  final bool showLabel;
  final double scale;

  const LevelBadge({
    super.key,
    required this.level,
    this.type = LevelBadgeType.level,
    this.showLabel = true,
    this.scale = 1,
  });

  static const List<List<Color>> _tiers = [
    [Color(0xFF89939D), Color(0xFFE2E8EF), Color(0xFF65717D)],
    [Color(0xFF147C53), Color(0xFF72F0B0), Color(0xFF075B3B)],
    [Color(0xFF1679C8), Color(0xFF75D5FF), Color(0xFF07519A)],
    [Color(0xFF673BC5), Color(0xFFB99AFF), Color(0xFF43218F)],
    [Color(0xFFC02D83), Color(0xFFFF9BD8), Color(0xFF83145B)],
    [Color(0xFFCA5424), Color(0xFFFFB078), Color(0xFF913313)],
    [Color(0xFFB18A16), Color(0xFFFFE58A), Color(0xFF82600A)],
    [Color(0xFF168F9A), Color(0xFF83F4EE), Color(0xFF08616B)],
    [Color(0xFFB33D45), Color(0xFFFFA0A5), Color(0xFF78232C)],
    [Color(0xFFB77A20), Color(0xFFFFE3A0), Color(0xFF80500C)],
    [Color(0xFFB18A16), Color(0xFFFFF0B0), Color(0xFF805A0B)],
  ];

  int get _safeLevel => level.clamp(0, 100);

  List<Color> get _colors {
    if (_safeLevel == 0) return _tiers[0];
    final tier = ((_safeLevel - 1) ~/ 10) + 1;
    return _tiers[tier.clamp(1, 10)];
  }

  String get _label {
    switch (type) {
      case LevelBadgeType.vip:
        return 'VIP';
      case LevelBadgeType.sending:
        return 'SEND';
      case LevelBadgeType.receiving:
        return 'RECV';
      case LevelBadgeType.level:
        return 'LV';
    }
  }

  IconData get _icon {
    switch (type) {
      case LevelBadgeType.vip:
        return Icons.workspace_premium;
      case LevelBadgeType.sending:
        return Icons.local_fire_department;
      case LevelBadgeType.receiving:
        return Icons.diamond;
      case LevelBadgeType.level:
        return Icons.military_tech;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = _colors;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 7 * scale,
        vertical: 4 * scale,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [colors[0], colors[1], colors[2]],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20 * scale),
        border: Border.all(
          color: colors[1],
          width: 1.2 * scale,
        ),
        boxShadow: [
          BoxShadow(
            color: colors[1].withOpacity(0.55),
            blurRadius: 7 * scale,
            spreadRadius: 0.5 * scale,
          ),
          BoxShadow(
            color: colors[2].withOpacity(0.45),
            blurRadius: 2 * scale,
            offset: Offset(0, 2 * scale),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _icon,
            size: 15 * scale,
            color: Colors.white,
            shadows: [
              Shadow(
                color: colors[2],
                blurRadius: 5 * scale,
              ),
            ],
          ),
          SizedBox(width: 3 * scale),
          if (showLabel) ...[
            Text(
              _label,
              style: TextStyle(
                color: Colors.white,
                fontSize: 9 * scale,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.3,
              ),
            ),
            SizedBox(width: 3 * scale),
          ],
          Text(
            '$_safeLevel',
            style: TextStyle(
              color: Colors.white,
              fontSize: 11 * scale,
              fontWeight: FontWeight.w900,
              shadows: [
                Shadow(
                  color: colors[2],
                  blurRadius: 4 * scale,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class LevelBadgePair extends StatelessWidget {
  final int sendingLevel;
  final int receivingLevel;
  final double scale;

  const LevelBadgePair({
    super.key,
    required this.sendingLevel,
    required this.receivingLevel,
    this.scale = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6 * scale,
      runSpacing: 5 * scale,
      children: [
        LevelBadge(
          level: sendingLevel,
          type: LevelBadgeType.sending,
          scale: scale,
        ),
        LevelBadge(
          level: receivingLevel,
          type: LevelBadgeType.receiving,
          scale: scale,
        ),
      ],
    );
  }
}

class VipLevelBadge extends StatelessWidget {
  final int level;
  final double scale;

  const VipLevelBadge({
    super.key,
    required this.level,
    this.scale = 1,
  });

  @override
  Widget build(BuildContext context) {
    return LevelBadge(
      level: level,
      type: LevelBadgeType.vip,
      scale: scale,
    );
  }
}
