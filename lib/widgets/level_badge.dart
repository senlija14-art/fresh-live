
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
      mainAxisSize: MainAxisSize.min,
      children: [
        _LevelBadge(
          level: sendingLevel,
          title: 'Sending Level',
          colors: const [
            Color(0xFFFFE58A),
            Color(0xFFFFB800),
            Color(0xFF9B5200),
          ],
        ),
        const SizedBox(width: 12),
        _LevelBadge(
          level: receivingLevel,
          title: 'Receiving Level',
          colors: const [
            Color(0xFFFFB5E8),
            Color(0xFFD83DAD),
            Color(0xFF762080),
          ],
        ),
      ],
    );
  }
}

class _LevelBadge extends StatelessWidget {
  final int level;
  final String title;
  final List<Color> colors;

  const _LevelBadge({
    required this.level,
    required this.title,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    final safeLevel = level.clamp(1, 100);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 104,
          height: 112,
          child: CustomPaint(
            painter: _BadgePainter(colors: colors),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.workspace_premium,
                    color: Colors.white,
                    size: 27,
                  ),
                  Text(
                    'LV $safeLevel',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      shadows: [
                        Shadow(
                          color: Colors.black54,
                          blurRadius: 4,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class _BadgePainter extends CustomPainter {
  final List<Color> colors;

  _BadgePainter({required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()
      ..shader = LinearGradient(
        colors: colors,
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Offset.zero & size);

    final path = Path()
      ..moveTo(center.dx, 2)
      ..lineTo(size.width * 0.72, size.height * 0.18)
      ..lineTo(size.width - 3, size.height * 0.36)
      ..lineTo(size.width * 0.83, size.height * 0.72)
      ..lineTo(center.dx, size.height - 3)
      ..lineTo(size.width * 0.17, size.height * 0.72)
      ..lineTo(3, size.height * 0.36)
      ..lineTo(size.width * 0.28, size.height * 0.18)
      ..close();

    canvas.drawShadow(path, Colors.black, 5, true);
    canvas.drawPath(path, paint);

    final border = Paint()
      ..color = Colors.white.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    canvas.drawPath(path, border);

    final wingPaint = Paint()
      ..color = colors.first.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < 3; i++) {
      final y = size.height * (0.34 + i * 0.11);
      canvas.drawLine(
        Offset(size.width * 0.25, y),
        Offset(size.width * 0.04, y - 8),
        wingPaint,
      );
      canvas.drawLine(
        Offset(size.width * 0.75, y),
        Offset(size.width * 0.96, y - 8),
        wingPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BadgePainter oldDelegate) {
    return oldDelegate.colors != colors;
  }
}
