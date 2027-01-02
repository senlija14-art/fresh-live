
import 'dart:math' as math;
import 'package:flutter/material.dart';

class RoomScreen extends StatefulWidget {
  final String roomId;
  final String roomName;
  final int seatCount;
  final bool isHost;

  const RoomScreen({
    super.key,
    required this.roomId,
    this.roomName = 'Fresh Live Room',
    this.seatCount = 10,
    this.isHost = false,
  });

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  static const Color gold = Color(0xFFFFD52B);
  static const Color navy = Color(0xFF00143C);
  static const Color dark = Color(0xFF000B28);

  int selectedTab = 0;

  int get seats =>
      [10, 12, 15, 20, 30].contains(widget.seatCount)
          ? widget.seatCount
          : 10;

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: const Color(0xFF201348),
      ),
    );
  }

  Widget circleButton(IconData icon, VoidCallback action) {
    return IconButton(
      onPressed: action,
      icon: Icon(icon, color: Colors.white, size: 32),
    );
  }

  Widget profileHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(15, 8, 12, 4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: gold, width: 2),
              boxShadow: [
                BoxShadow(
                  color: gold.withValues(alpha: .5),
                  blurRadius: 10,
                ),
              ],
            ),
            child: const CircleAvatar(
              radius: 22,
              backgroundColor: Color(0xFF783D65),
              child: Icon(Icons.person, color: Colors.white, size: 27),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                color: const Color(0xDD020A20),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: const Color(0xFF4A5274)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Fresh Live User',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    'ID: ${widget.roomId}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
          circleButton(
            Icons.share_outlined,
            () => message('Share will be connected later.'),
          ),
          circleButton(
            Icons.power_settings_new,
            () => Navigator.of(context).maybePop(),
          ),
        ],
      ),
    );
  }

  Widget roomTitle() {
    return SizedBox(
      height: 70,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 255,
            height: 48,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF2A1000),
                  Color(0xFF090817),
                  Color(0xFF2A1000),
                ],
              ),
              border: Border.all(color: gold, width: 3),
              boxShadow: [
                BoxShadow(
                  color: gold.withValues(alpha: .5),
                  blurRadius: 12,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Row(
              children: [
                const SizedBox(width: 18),
                const Icon(Icons.diamond, color: gold, size: 16),
                Expanded(
                  child: Text(
                    widget.roomName,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: gold,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      shadows: [
                        Shadow(color: Colors.orange, blurRadius: 9),
                      ],
                    ),
                  ),
                ),
                const Icon(Icons.diamond, color: gold, size: 16),
                const SizedBox(width: 18),
              ],
            ),
          ),
          Positioned(
            top: -1,
            child: Icon(
              Icons.workspace_premium,
              size: 39,
              color: gold,
              shadows: [
                Shadow(color: gold, blurRadius: 15),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget topCounters() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: const Color(0xD9000A20),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(color: const Color(0xFF354B70)),
            ),
            child: const Row(
              children: [
                Icon(Icons.emoji_events, color: gold, size: 25),
                SizedBox(width: 5),
                Text(
                  '0',
                  style: TextStyle(
                    color: gold,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          const CircleAvatar(
            radius: 19,
            backgroundColor: Color(0xFF713C5B),
            child: Icon(Icons.person, color: Colors.white),
          ),
          const SizedBox(width: 7),
          Container(
            width: 43,
            height: 43,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF173C0D),
              border: Border.all(color: gold, width: 2),
              boxShadow: [
                BoxShadow(
                  color: gold.withValues(alpha: .4),
                  blurRadius: 9,
                ),
              ],
            ),
            child: const Text(
              '1',
              style: TextStyle(
                color: gold,
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget emptySeat(int number) {
    return GestureDetector(
      onTap: () => message('Seat $number will be connected later.'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 59,
            height: 59,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF071A40),
              border: Border.all(color: gold, width: 2.5),
              boxShadow: [
                BoxShadow(
                  color: gold.withValues(alpha: .35),
                  blurRadius: 9,
                ),
                const BoxShadow(
                  color: Color(0xFF172E61),
                  blurRadius: 3,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: const Center(
              child: Icon(
                Icons.chair_alt_rounded,
                color: gold,
                size: 36,
                shadows: [
                  Shadow(color: Colors.orange, blurRadius: 8),
                ],
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            '$number',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget hostSeat(int number) {
    return GestureDetector(
      onTap: () => message('Host seat'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Container(
                width: 72,
                height: 72,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: gold, width: 3),
                  boxShadow: [
                    BoxShadow(
                      color: gold.withValues(alpha: .9),
                      blurRadius: 19,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: const CircleAvatar(
                  backgroundColor: Color(0xFF8A4355),
                  child: Icon(
                    Icons.person,
                    color: Colors.white,
                    size: 43,
                  ),
                ),
              ),
              const Positioned(
                top: -24,
                child: Icon(
                  Icons.workspace_premium,
                  color: gold,
                  size: 31,
                  shadows: [
                    Shadow(color: gold, blurRadius: 12),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          const Text(
            'Host',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.card_giftcard, color: gold, size: 17),
              SizedBox(width: 3),
              Text(
                '0',
                style: TextStyle(color: gold, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget seatGrid() {
    final hostIndex = seats >= 8 ? 7 : seats ~/ 2;

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 8),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: seats,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 5,
          mainAxisExtent: 91,
          crossAxisSpacing: 2,
          mainAxisSpacing: 10,
        ),
        itemBuilder: (context, index) {
          return index == hostIndex
              ? hostSeat(index + 1)
              : emptySeat(index + 1);
        },
      ),
    );
  }

  Widget tabs() {
    const labels = ['All', 'Chat', 'Gifts', 'Notify'];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 15, 0),
      child: Row(
        children: List.generate(labels.length, (index) {
          final active = selectedTab == index;

          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() => selectedTab = index);
                if (index != 0) {
                  message('${labels[index]} will be connected later.');
                }
              },
              child: Column(
                children: [
                  Text(
                    labels[index],
                    style: TextStyle(
                      color: active ? gold : Colors.white,
                      fontSize: 18,
                      fontWeight:
                          active ? FontWeight.bold : FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Container(
                    height: 4,
                    width: active ? 37 : 0,
                    decoration: BoxDecoration(
                      color: gold,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: gold.withValues(alpha: .6),
                          blurRadius: 7,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget welcomeMessage() {
    return Container(
      margin: const EdgeInsets.fromLTRB(17, 9, 17, 5),
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: const Color(0xE9000C29),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFF243A69)),
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 8,
          ),
        ],
      ),
      child: const Row(
        children: [
          Icon(
            Icons.campaign_rounded,
            color: gold,
            size: 27,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Welcome to Fresh Live. Please respect each other and talk politely.',
              style: TextStyle(
                color: Color(0xFFFFE75D),
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget floatingShortcut(
    IconData icon,
    String label,
  ) {
    return GestureDetector(
      onTap: () => message('$label will be connected later.'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 17),
        width: 67,
        height: 67,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFF071B43),
          border: Border.all(color: gold, width: 2),
          boxShadow: [
            BoxShadow(
              color: gold.withValues(alpha: .55),
              blurRadius: 12,
              spreadRadius: 1,
            ),
          ],
        ),
        child: Icon(
          icon,
          color: gold,
          size: 38,
          shadows: const [
            Shadow(color: Colors.orange, blurRadius: 10),
          ],
        ),
      ),
    );
  }

  Widget bottomControl(
    IconData icon,
    String label,
  ) {
    return GestureDetector(
      onTap: () => message('$label will be connected later.'),
      child: Container(
        width: 55,
        height: 55,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFF080D2B),
          border: Border.all(
            color: const Color(0xFF5B4D9A),
            width: 1.5,
          ),
          boxShadow: const [
            BoxShadow(
              color: Colors.black45,
              blurRadius: 8,
            ),
          ],
        ),
        child: Icon(icon, color: Colors.white, size: 29),
      ),
    );
  }

  Widget giftButton() {
    return GestureDetector(
      onTap: () => message('Gift system will be connected later.'),
      child: Container(
        width: 82,
        height: 82,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
            colors: [
              Color(0xFF145B19),
              Color(0xFF06300E),
              Color(0xFF06152B),
            ],
          ),
          border: Border.all(color: gold, width: 3),
          boxShadow: [
            BoxShadow(
              color: gold.withValues(alpha: .8),
              blurRadius: 17,
              spreadRadius: 3,
            ),
          ],
        ),
        child: const Icon(
          Icons.card_giftcard,
          color: gold,
          size: 48,
          shadows: [
            Shadow(color: Colors.orange, blurRadius: 14),
          ],
        ),
      ),
    );
  }

  Widget bottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0x00000B29),
            Color(0xCC070B2B),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          bottomControl(Icons.chat_bubble_outline, 'Chat'),
          bottomControl(Icons.mic_none_rounded, 'Microphone'),
          bottomControl(Icons.emoji_emotions_outlined, 'Emoji'),
          giftButton(),
          bottomControl(Icons.volume_up_outlined, 'Volume'),
          bottomControl(Icons.mail_outline, 'Message'),
          bottomControl(Icons.grid_view_rounded, 'More'),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: navy,
      body: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(
              painter: _StarPainter(),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xFF00102F),
                      Color(0xFF001D4D),
                      Color(0xFF090D35),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                profileHeader(),
                topCounters(),
                roomTitle(),
                Expanded(
                  child: Stack(
                    children: [
                      SingleChildScrollView(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          children: [
                            seatGrid(),
                            tabs(),
                            welcomeMessage(),
                            const SizedBox(height: 125),
                          ],
                        ),
                      ),
                      Positioned(
                        right: 12,
                        bottom: 12,
                        child: Column(
                          children: [
                            floatingShortcut(
                              Icons.music_note_rounded,
                              'Music',
                            ),
                            floatingShortcut(
                              Icons.directions_car_rounded,
                              'Cars',
                            ),
                            floatingShortcut(
                              Icons.sports_esports_rounded,
                              'Games',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                bottomBar(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StarPainter extends CustomPainter {
  const _StarPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(27);

    for (int i = 0; i < 180; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final radius = .5 + random.nextDouble() * 1.5;

      final paint = Paint()
        ..color = Color.lerp(
          const Color(0xFF63B9FF),
          const Color(0xFFFFE9A0),
          random.nextDouble(),
        )!
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          1.3,
        );

      canvas.drawCircle(
        Offset(x, y),
        radius,
        paint,
      );

      if (i % 13 == 0) {
        final glow = Paint()
          ..color = const Color(0x8877C8FF)
          ..strokeWidth = 1;

        canvas.drawLine(
          Offset(x - 7, y),
          Offset(x + 7, y),
          glow,
        );

        canvas.drawLine(
          Offset(x, y - 7),
          Offset(x, y + 7),
          glow,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
