
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const Color bagDarkGreen = Color(0xFF001B12);
const Color bagGreen = Color(0xFF063323);
const Color bagBrightGreen = Color(0xFF20D99A);
const Color bagGold = Color(0xFFFFD45C);

class FrameInfo {
  final String id;
  final String name;
  final String subtitle;
  final List<Color> colors;
  final IconData symbol;

  const FrameInfo({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.colors,
    required this.symbol,
  });
}

const List<FrameInfo> vipFrames = [
  FrameInfo(
    id: 'royal_queen',
    name: 'Royal Queen',
    subtitle: 'Royal Golden Crown',
    colors: [Color(0xFFFFF1A8), Color(0xFFFFB300), Color(0xFFFFE58A)],
    symbol: Icons.workspace_premium,
  ),
  FrameInfo(
    id: 'diamond_star',
    name: 'Diamond Star',
    subtitle: 'Crystal Diamond',
    colors: [Color(0xFFE0FFFF), Color(0xFF2196F3), Color(0xFF80DEEA)],
    symbol: Icons.diamond,
  ),
  FrameInfo(
    id: 'golden_dragon',
    name: 'Golden Dragon',
    subtitle: 'Legendary Dragon',
    colors: [Color(0xFFFFE082), Color(0xFFB71C1C), Color(0xFFFF9800)],
    symbol: Icons.local_fire_department,
  ),
  FrameInfo(
    id: 'angel_princess',
    name: 'Angel Princess',
    subtitle: 'Heavenly Wings',
    colors: [Color(0xFFFFFFFF), Color(0xFF80CBC4), Color(0xFFFFE0B2)],
    symbol: Icons.auto_awesome,
  ),
  FrameInfo(
    id: 'love_infinity',
    name: 'Love Infinity',
    subtitle: 'Royal Love',
    colors: [Color(0xFFFF80AB), Color(0xFFC2185B), Color(0xFFFFD1DC)],
    symbol: Icons.favorite,
  ),
  FrameInfo(
    id: 'phoenix_queen',
    name: 'Phoenix Queen',
    subtitle: 'Fire Wings',
    colors: [Color(0xFFFFD180), Color(0xFFE65100), Color(0xFFFF5252)],
    symbol: Icons.local_fire_department,
  ),
  FrameInfo(
    id: 'galaxy_emperor',
    name: 'Galaxy Emperor',
    subtitle: 'Universe Royal',
    colors: [Color(0xFFE1BEE7), Color(0xFF311B92), Color(0xFF7C4DFF)],
    symbol: Icons.nightlight_round,
  ),
  FrameInfo(
    id: 'ice_princess',
    name: 'Ice Princess',
    subtitle: 'Frozen Crystal',
    colors: [Color(0xFFE1F5FE), Color(0xFF0288D1), Color(0xFFB3E5FC)],
    symbol: Icons.ac_unit,
  ),
  FrameInfo(
    id: 'neon_legend',
    name: 'Neon Legend',
    subtitle: 'Cyber Light',
    colors: [Color(0xFF80FFFF), Color(0xFF651FFF), Color(0xFFE040FB)],
    symbol: Icons.bolt,
  ),
];

FrameInfo? frameInfo(String id) {
  for (final frame in vipFrames) {
    if (frame.id == id) return frame;
  }
  return null;
}

class VipFrameAvatar extends StatelessWidget {
  final String frameId;
  final double size;
  final Widget child;

  const VipFrameAvatar({
    super.key,
    required this.frameId,
    required this.size,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final frame = frameInfo(frameId);

    if (frame == null) {
      return SizedBox(
        width: size,
        height: size,
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: bagGold,
          ),
          child: ClipOval(child: child),
        ),
      );
    }

    return SizedBox(
      width: size + 34,
      height: size + 38,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size + 34, size + 38),
            painter: PremiumFramePainter(frame),
          ),
          Container(
            width: size,
            height: size,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: frame.colors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: frame.colors[1].withOpacity(0.7),
                  blurRadius: 15,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
              ),
              child: ClipOval(child: child),
            ),
          ),
          Positioned(
            top: 0,
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: frame.colors),
                border: Border.all(color: Colors.white, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: frame.colors[1].withOpacity(0.7),
                    blurRadius: 9,
                  ),
                ],
              ),
              child: Icon(
                frame.symbol,
                color: Colors.white,
                size: size * 0.22,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PremiumFramePainter extends CustomPainter {
  final FrameInfo frame;

  PremiumFramePainter(this.frame);

  void drawStar(Canvas canvas, Offset center, double radius, Color color) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();

    for (int i = 0; i < 10; i++) {
      final angle = -1.5708 + i * 3.14159 / 5;
      final r = i.isEven ? radius : radius * 0.35;
      final point = Offset(
        center.dx + r * _cos(angle),
        center.dy + r * _sin(angle),
      );

      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }

    path.close();
    canvas.drawPath(path, paint);
  }

  double _cos(double value) {
    return _trig(value, true);
  }

  double _sin(double value) {
    return _trig(value, false);
  }

  double _trig(double value, bool cosine) {
    // Small fixed-angle approximation for decorative points.
    final shifted = cosine ? value + 1.5708 : value;
    final x = shifted % 6.28318;
    final sign = x > 3.14159 ? -1.0 : 1.0;
    final y = x > 3.14159 ? x - 4.71239 : x - 1.5708;
    return sign * (1 - y * y / 2 + y * y * y * y / 24);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.37;

    final glow = Paint()
      ..color = frame.colors[1].withOpacity(0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);

    canvas.drawCircle(center, radius + 3, glow);

    final outer = Paint()
      ..shader = LinearGradient(
        colors: frame.colors,
      ).createShader(Rect.fromCircle(center: center, radius: radius + 10))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;

    canvas.drawCircle(center, radius + 7, outer);

    final inner = Paint()
      ..color = Colors.white.withOpacity(0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    canvas.drawCircle(center, radius + 12, inner);

    final goldPaint = Paint()
      ..color = frame.colors.first
      ..style = PaintingStyle.fill;

    final darkPaint = Paint()
      ..color = frame.colors[1]
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    // Decorative crown.
    final crown = Path()
      ..moveTo(center.dx - 17, center.dy - radius - 2)
      ..lineTo(center.dx - 14, center.dy - radius - 17)
      ..lineTo(center.dx - 5, center.dy - radius - 9)
      ..lineTo(center.dx, center.dy - radius - 23)
      ..lineTo(center.dx + 6, center.dy - radius - 9)
      ..lineTo(center.dx + 15, center.dy - radius - 17)
      ..lineTo(center.dx + 18, center.dy - radius - 2)
      ..close();

    canvas.drawPath(crown, goldPaint);
    canvas.drawPath(crown, darkPaint);

    canvas.drawCircle(
      Offset(center.dx, center.dy - radius - 17),
      3,
      Paint()..color = Colors.white,
    );

    // Side ornaments.
    for (int side = -1; side <= 1; side += 2) {
      final x = center.dx + side * (radius + 10);

      final ornament = Path()
        ..moveTo(x, center.dy - 17)
        ..quadraticBezierTo(
          x + side * 13,
          center.dy,
          x,
          center.dy + 17,
        )
        ..quadraticBezierTo(
          x - side * 8,
          center.dy,
          x,
          center.dy - 17,
        );

      canvas.drawPath(ornament, goldPaint);
      canvas.drawPath(ornament, darkPaint);
    }

    // Sparkles around the frame.
    for (int i = 0; i < 8; i++) {
      final angle = i * 0.785398;
      final point = Offset(
        center.dx + (radius + 15) * _cos(angle),
        center.dy + (radius + 15) * _sin(angle),
      );

      drawStar(
        canvas,
        point,
        i.isEven ? 5 : 3,
        i.isEven ? Colors.white : frame.colors.last,
      );
    }

    // Different decorative details for each frame.
    if (frame.id == 'diamond_star' ||
        frame.id == 'ice_princess') {
      for (int i = 0; i < 4; i++) {
        final x = center.dx - 23 + i * 15;
        final y = center.dy + radius + 12;

        final diamond = Path()
          ..moveTo(x, y - 6)
          ..lineTo(x + 6, y)
          ..lineTo(x, y + 6)
          ..lineTo(x - 6, y)
          ..close();

        canvas.drawPath(diamond, Paint()..color = Colors.white);
      }
    } else if (frame.id == 'love_infinity') {
      drawStar(
        canvas,
        Offset(center.dx, center.dy + radius + 12),
        8,
        const Color(0xFFFF80AB),
      );
    } else if (frame.id == 'golden_dragon' ||
        frame.id == 'phoenix_queen') {
      final flamePaint = Paint()
        ..color = frame.colors.last
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;

      for (int side = -1; side <= 1; side += 2) {
        final path = Path()
          ..moveTo(center.dx + side * (radius + 7), center.dy - 12)
          ..quadraticBezierTo(
            center.dx + side * (radius + 24),
            center.dy,
            center.dx + side * (radius + 8),
            center.dy + 15,
          );

        canvas.drawPath(path, flamePaint);
      }
    } else if (frame.id == 'galaxy_emperor') {
      final orbit = Paint()
        ..color = frame.colors.last.withOpacity(0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;

      canvas.drawOval(
        Rect.fromCenter(
          center: center,
          width: size.width - 5,
          height: size.height * 0.72,
        ),
        orbit,
      );
    } else if (frame.id == 'neon_legend') {
      final neon = Paint()
        ..color = frame.colors.last
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;

      canvas.drawCircle(center, radius + 17, neon);
    } else if (frame.id == 'angel_princess') {
      final wingPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;

      for (int side = -1; side <= 1; side += 2) {
        final wing = Path()
          ..moveTo(center.dx + side * 20, center.dy - 10)
          ..quadraticBezierTo(
            center.dx + side * 39,
            center.dy - 25,
            center.dx + side * 24,
            center.dy + 15,
          );

        canvas.drawPath(wing, wingPaint);
      }
    } else if (frame.id == 'royal_queen') {
      drawStar(
        canvas,
        Offset(center.dx, center.dy + radius + 14),
        7,
        bagGold,
      );
    }
  }

  @override
  bool shouldRepaint(covariant PremiumFramePainter oldDelegate) {
    return oldDelegate.frame.id != frame.id;
  }
}

class ItemBagScreen extends StatefulWidget {
  final String currentFrame;

  const ItemBagScreen({
    super.key,
    this.currentFrame = '',
  });

  @override
  State<ItemBagScreen> createState() => _ItemBagScreenState();
}

class _ItemBagScreenState extends State<ItemBagScreen> {
  late String selectedFrame;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    selectedFrame = widget.currentFrame;
  }

  Future<void> _useFrame(String frameId) async {
    if (saving || selectedFrame == frameId) return;

    final user = Supabase.instance.client.auth.currentUser;

    if (user == null) {
      _message('Please login first');
      return;
    }

    setState(() => saving = true);

    try {
      await Supabase.instance.client
          .from('profiles')
          .update({'selected_frame': frameId})
          .eq('user_id', user.id);

      if (!mounted) return;

      setState(() {
        selectedFrame = frameId;
        saving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${frameInfo(frameId)!.name} applied successfully!'),
          backgroundColor: bagGreen,
        ),
      );

      Navigator.pop(context, frameId);
    } catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      _message('Frame save failed: $e');
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Widget _buildPreview(FrameInfo frame) {
    return VipFrameAvatar(
      frameId: frame.id,
      size: 82,
      child: Container(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [Color(0xFF315C47), Color(0xFF10291D)],
          ),
        ),
        child: const Icon(
          Icons.person,
          color: Colors.white,
          size: 49,
        ),
      ),
    );
  }

  Widget _buildFrameCard(FrameInfo frame) {
    final isSelected = selectedFrame == frame.id;

    return Container(
      padding: const EdgeInsets.fromLTRB(5, 9, 5, 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isSelected
              ? [
                  const Color(0xFF155C3D),
                  const Color(0xFF082C1D),
                ]
              : [
                  const Color(0xFF153C2C),
                  const Color(0xFF092319),
                ],
        ),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: isSelected ? bagGold : frame.colors[1].withOpacity(0.7),
          width: isSelected ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: frame.colors[1].withOpacity(0.17),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildPreview(frame),
          const SizedBox(height: 7),
          Text(
            frame.name,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            frame.subtitle,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white60,
              fontSize: 9,
            ),
          ),
          const SizedBox(height: 7),
          SizedBox(
            width: double.infinity,
            height: 31,
            child: ElevatedButton(
              onPressed: saving || isSelected
                  ? null
                  : () => _useFrame(frame.id),
              style: ElevatedButton.styleFrom(
                backgroundColor: isSelected
                    ? const Color(0xFF087C49)
                    : frame.colors[1],
                disabledBackgroundColor: isSelected
                    ? const Color(0xFF087C49)
                    : Colors.grey.shade700,
                foregroundColor: Colors.white,
                padding: EdgeInsets.zero,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              child: Text(
                isSelected ? 'APPLIED ✓' : 'USE FRAME',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bagDarkGreen,
      appBar: AppBar(
        title: const Text(
          'Item Bag',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
          ),
        ),
        backgroundColor: bagDarkGreen,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(12, 12, 12, 10),
            padding: const EdgeInsets.symmetric(vertical: 17, horizontal: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF075C3A),
                  Color(0xFF00301E),
                  Color(0xFF087C49),
                ],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: bagGold, width: 1.3),
              boxShadow: [
                BoxShadow(
                  color: bagGold.withOpacity(0.12),
                  blurRadius: 15,
                ),
              ],
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.workspace_premium,
                  color: bagGold,
                  size: 38,
                ),
                SizedBox(height: 7),
                Text(
                  'VIP FRAME COLLECTION',
                  style: TextStyle(
                    color: bagGold,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Choose your royal identity frame',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 2, 14, 10),
            child: Row(
              children: [
                const Icon(
                  Icons.diamond,
                  color: bagGold,
                  size: 19,
                ),
                const SizedBox(width: 7),
                const Text(
                  'Premium Frames',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Text(
                  '${vipFrames.length} Frames',
                  style: const TextStyle(
                    color: bagBrightGreen,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(11, 3, 11, 20),
              itemCount: vipFrames.length,
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 11,
                crossAxisSpacing: 9,
                childAspectRatio: 0.65,
              ),
              itemBuilder: (context, index) {
                return _buildFrameCard(vipFrames[index]);
              },
            ),
          ),
          if (saving)
            const LinearProgressIndicator(
              color: bagBrightGreen,
              backgroundColor: bagGreen,
            ),
        ],
      ),
    );
  }
}
