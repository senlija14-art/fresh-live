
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
  static const gold = Color(0xFFFFD638);
  static const navy = Color(0xFF00143C);

  int tab = 0;

  int get seats =>
      [10, 12, 15, 20, 30].contains(widget.seatCount)
          ? widget.seatCount
          : 10;

  void info(String value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(value),
        backgroundColor: const Color(0xFF17133B),
      ),
    );
  }

  Widget roundButton(IconData icon, VoidCallback onTap, {double size = 39}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xCC071331),
          border: Border.all(
            color: const Color(0xFF514A83),
            width: 1,
          ),
        ),
        child: Icon(icon, color: Colors.white, size: size * .53),
      ),
    );
  }

  Widget header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 5, 8, 3),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: gold, width: 2),
            ),
            child: const CircleAvatar(
              radius: 19,
              backgroundColor: Color(0xFF773A52),
              child: Icon(Icons.person, color: Colors.white, size: 23),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: const Color(0xE900091F),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0xFF39466B)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Fresh Live User',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'ID: ${widget.roomId}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 5),
          roundButton(
            Icons.share_outlined,
            () => info('Share will be connected later.'),
            size: 38,
          ),
          const SizedBox(width: 5),
          roundButton(
            Icons.power_settings_new,
            () => Navigator.of(context).maybePop(),
            size: 38,
          ),
        ],
      ),
    );
  }

  Widget counters() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 4,
            ),
            decoration: BoxDecoration(
              color: const Color(0xD9000A20),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFF35476A)),
            ),
            child: const Row(
              children: [
                Icon(Icons.emoji_events, color: gold, size: 22),
                SizedBox(width: 3),
                Text(
                  '0',
                  style: TextStyle(
                    color: gold,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          const CircleAvatar(
            radius: 14,
            backgroundColor: Color(0xFF713D55),
            child: Icon(Icons.person, color: Colors.white, size: 17),
          ),
          const SizedBox(width: 5),
          Container(
            width: 29,
            height: 29,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF173A0D),
              border: Border.all(color: gold, width: 1.5),
            ),
            child: const Text(
              '1',
              style: TextStyle(
                color: gold,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget titleBanner() {
    return SizedBox(
      height: 65,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 190,
            height: 37,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF100B19),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: gold, width: 2),
              boxShadow: [
                BoxShadow(
                  color: gold.withValues(alpha: .45),
                  blurRadius: 9,
                ),
              ],
            ),
            child: Center(
              child: Text(
                widget.roomName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: gold,
                  fontWeight: FontWeight.w900,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          const Positioned(
            top: 0,
            child: Icon(
              Icons.workspace_premium,
              color: gold,
              size: 29,
              shadows: [Shadow(color: gold, blurRadius: 9)],
            ),
          ),
        ],
      ),
    );
  }

  Widget seat(int number, bool isHost) {
    final diameter = isHost ? 49.0 : 43.0;

    return GestureDetector(
      onTap: () => info(
        isHost ? 'Host seat' : 'Seat $number will be connected later.',
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 48,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: diameter,
                  height: diameter,
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF071A40),
                    border: Border.all(color: gold, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: gold.withValues(alpha: .35),
                        blurRadius: 7,
                      ),
                    ],
                  ),
                  child: isHost
                      ? const CircleAvatar(
                          backgroundColor: Color(0xFF863E56),
                          child: Icon(
                            Icons.person,
                            color: Colors.white,
                            size: 29,
                          ),
                        )
                      : const Icon(
                          Icons.chair_alt_rounded,
                          color: gold,
                          size: 29,
                          shadows: [
                            Shadow(color: Colors.orange, blurRadius: 7),
                          ],
                        ),
                ),
                if (isHost)
                  const Positioned(
                    top: -10,
                    child: Icon(
                      Icons.workspace_premium,
                      color: gold,
                      size: 22,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            isHost ? 'Host' : '$number',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (isHost)
            const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.card_giftcard, color: gold, size: 12),
                SizedBox(width: 2),
                Text(
                  '0',
                  style: TextStyle(color: gold, fontSize: 10),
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
      padding: const EdgeInsets.fromLTRB(8, 5, 8, 3),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: seats,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 5,
          mainAxisExtent: 68,
          crossAxisSpacing: 0,
          mainAxisSpacing: 9,
        ),
        itemBuilder: (context, index) {
          return seat(index + 1, index == hostIndex);
        },
      ),
    );
  }

  Widget tabs() {
    const labels = ['All', 'Chat', 'Gifts', 'Notify'];

    return Padding(
      padding: const EdgeInsets.fromLTRB(15, 4, 15, 0),
      child: Row(
        children: List.generate(labels.length, (i) {
          final active = tab == i;

          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() => tab = i);
                if (i != 0) info('${labels[i]} will be connected later.');
              },
              child: Column(
                children: [
                  Text(
                    labels[i],
                    style: TextStyle(
                      color: active ? gold : Colors.white,
                      fontSize: 16,
                      fontWeight:
                          active ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Container(
                    width: active ? 25 : 0,
                    height: 3,
                    decoration: BoxDecoration(
                      color: gold,
                      borderRadius: BorderRadius.circular(5),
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

  Widget welcome() {
    return Container(
      margin: const EdgeInsets.fromLTRB(11, 7, 40, 5),
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: const Color(0xE9000C29),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: const Color(0xFF243A69)),
      ),
      child: const Row(
        children: [
          Icon(Icons.campaign_rounded, color: gold, size: 22),
          SizedBox(width: 7),
          Expanded(
            child: Text(
              'Welcome to Fresh Live. Please respect each other and talk politely.',
              style: TextStyle(
                color: Color(0xFFFFE75D),
                fontWeight: FontWeight.w600,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget sideIcon(IconData icon, String label) {
    return GestureDetector(
      onTap: () => info('$label will be connected later.'),
      child: Container(
        margin: const EdgeInsets.only(bottom: 13),
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFF071B43),
          border: Border.all(color: gold, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: gold.withValues(alpha: .4),
              blurRadius: 8,
            ),
          ],
        ),
        child: Icon(icon, color: gold, size: 27),
      ),
    );
  }

  Widget bottomIcon(IconData icon, String label) {
    return GestureDetector(
      onTap: () => info('$label will be connected later.'),
      child: Container(
        width: 41,
        height: 41,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFF080D2B),
          border: Border.all(color: const Color(0xFF514A83)),
        ),
        child: Icon(icon, color: Colors.white, size: 23),
      ),
    );
  }

  Widget gift() {
    return GestureDetector(
      onTap: () => info('Gift system will be connected later.'),
      child: Container(
        width: 62,
        height: 62,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
            colors: [
              Color(0xFF17621A),
              Color(0xFF062B13),
              Color(0xFF06152B),
            ],
          ),
          border: Border.all(color: gold, width: 2.5),
          boxShadow: [
            BoxShadow(
              color: gold.withValues(alpha: .7),
              blurRadius: 12,
              spreadRadius: 1,
            ),
          ],
        ),
        child: const Icon(
          Icons.card_giftcard,
          color: gold,
          size: 36,
        ),
      ),
    );
  }

  Widget bottomBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 5, 8, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          bottomIcon(Icons.chat_bubble_outline, 'Chat'),
          bottomIcon(Icons.mic_none, 'Microphone'),
          bottomIcon(Icons.emoji_emotions_outlined, 'Emoji'),
          gift(),
          bottomIcon(Icons.volume_up_outlined, 'Volume'),
          bottomIcon(Icons.mail_outline, 'Message'),
          bottomIcon(Icons.grid_view_rounded, 'More'),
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
                      Color(0xFF00102E),
                      Color(0xFF001B49),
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
                header(),
                counters(),
                titleBanner(),
                Expanded(
                  child: Stack(
                    children: [
                      SingleChildScrollView(
                        child: Column(
                          children: [
                            seatGrid(),
                            tabs(),
                            welcome(),
                          ],
                        ),
                      ),
                      Positioned(
                        right: 7,
                        bottom: 18,
                        child: Column(
                          children: [
                            sideIcon(Icons.music_note, 'Music'),
                            sideIcon(Icons.directions_car, 'Cars'),
                            sideIcon(Icons.sports_esports, 'Games'),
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

    for (int i = 0; i < 170; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final radius = .4 + random.nextDouble() * 1.1;

      final paint = Paint()
        ..color = Color.lerp(
          const Color(0xFF65BFFF),
          const Color(0xFFFFE9A0),
          random.nextDouble(),
        )!;

      canvas.drawCircle(Offset(x, y), radius, paint);

      if (i % 14 == 0) {
        final glow = Paint()
          ..color = const Color(0x9977C8FF)
          ..strokeWidth = .8;

        canvas.drawLine(
          Offset(x - 5, y),
          Offset(x + 5, y),
          glow,
        );
        canvas.drawLine(
          Offset(x, y - 5),
          Offset(x, y + 5),
          glow,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
