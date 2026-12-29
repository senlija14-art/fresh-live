
import 'package:flutter/material.dart';

class FreshIdLevelBadge extends StatelessWidget {
  final int level;
  final bool compact;
  final bool showLabel;

  const FreshIdLevelBadge({
    super.key,
    required this.level,
    this.compact = false,
    this.showLabel = true,
  });

  int get _safeLevel => level.clamp(1, 100);

  Color get _levelColor {
    final value = _safeLevel;

    if (value <= 5) {
      return const Color(0xFF2196F3);
    } else if (value <= 10) {
      return const Color(0xFF20B978);
    } else if (value <= 20) {
      return const Color(0xFF9B59D0);
    } else if (value <= 50) {
      return const Color(0xFFFFB52E);
    } else {
      return const Color(0xFFE53945);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _levelColor;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 5 : 8,
        vertical: compact ? 2 : 4,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color,
            color.withOpacity(0.72),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity(0.75),
          width: 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.25),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.workspace_premium_rounded,
            size: compact ? 10 : 13,
            color: Colors.white,
          ),
          if (showLabel) ...[
            const SizedBox(width: 3),
            Text(
              'Lv.${_safeLevel}',
              style: TextStyle(
                color: Colors.white,
                fontSize: compact ? 9 : 11,
                fontWeight: FontWeight.w800,
                height: 1,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
