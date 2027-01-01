
import 'package:flutter/material.dart';

class LevelDetailsScreen extends StatefulWidget {
  final String displayName;
  final String photoUrl;
  final int wealthLevel;
  final int charmLevel;
  final int gameLevel;
  final int currentExp;
  final int nextLevelExp;

  const LevelDetailsScreen({
    super.key,
    required this.displayName,
    required this.photoUrl,
    required this.wealthLevel,
    required this.charmLevel,
    required this.gameLevel,
    this.currentExp = 0,
    this.nextLevelExp = 1000000,
  });

  @override
  State<LevelDetailsScreen> createState() =>
      _LevelDetailsScreenState();
}

class _LevelDetailsScreenState
    extends State<LevelDetailsScreen> {
  static const Color gold = Color(0xFFFFC52E);
  static const Color background = Color(0xFF071B08);

  int selectedTab = 0;

  int get currentLevel {
    if (selectedTab == 0) {
      return widget.wealthLevel.clamp(1, 100).toInt();
    }
    if (selectedTab == 1) {
      return widget.charmLevel.clamp(1, 100).toInt();
    }
    return widget.gameLevel.clamp(1, 100).toInt();
  }

  int get safeTarget =>
      widget.nextLevelExp <= 0 ? 1 : widget.nextLevelExp;

  int get safeExp =>
      widget.currentExp.clamp(0, safeTarget).toInt();

  double get progress =>
      (safeExp / safeTarget).clamp(0.0, 1.0).toDouble();

  int get remaining =>
      (safeTarget - safeExp).clamp(0, safeTarget).toInt();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Column(
          children: [
            topBar(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                children: [
                  levelStage(),
                  const SizedBox(height: 24),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 7,
                      backgroundColor: Colors.white24,
                      valueColor:
                          const AlwaysStoppedAnimation(
                        Color(0xFFFFC5B5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        formatNumber(safeExp),
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        formatNumber(safeTarget),
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Lv. ${currentLevel < 100 ? currentLevel + 1 : 100}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white70,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    currentLevel >= 100
                        ? 'Maximum Level Reached'
                        : 'Need ${formatNumber(remaining)} EXP to upgrade',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 145),
                  levelBadges(),
                  const SizedBox(height: 65),
                  const Text(
                    'How to upgrade',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 18),
                  upgradeRow(
                    selectedTab == 0
                        ? 'Sending Gifts'
                        : selectedTab == 1
                            ? 'Receiving Gifts'
                            : 'Playing Games',
                    Icons.card_giftcard,
                  ),
                  const Divider(
                    color: Colors.white12,
                    height: 35,
                  ),
                  upgradeRow(
                    'Buy a Vehicle',
                    Icons.directions_car,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget topBar() {
    const tabs = ['Wealth', 'Charm', 'Game'];

    return SizedBox(
      height: 58,
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(
              Icons.arrow_back_ios,
              color: Colors.white,
            ),
          ),
          for (int i = 0; i < tabs.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    selectedTab = i;
                  });
                },
                child: Center(
                  child: Text(
                    tabs[i],
                    style: TextStyle(
                      color: selectedTab == i
                          ? Colors.white
                          : Colors.white54,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget levelStage() {
    return SizedBox(
      height: 225,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 12,
            height: 170,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF54F321),
                    Color(0xFF128B20),
                    Color(0xFF064216),
                  ],
                ),
                border: Border.all(
                  color: const Color(0xFF9BFF58),
                  width: 2,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x9900B83B),
                    blurRadius: 22,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 95,
            child: Row(
              children: [
                curtain(),
                const Spacer(),
                Transform.flip(
                  flipX: true,
                  child: curtain(),
                ),
              ],
            ),
          ),
          Positioned(
            top: 38,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: CircleAvatar(
                radius: 47,
                backgroundImage: widget.photoUrl.isNotEmpty
                    ? NetworkImage(widget.photoUrl)
                    : null,
                child: widget.photoUrl.isEmpty
                    ? const Icon(
                        Icons.person,
                        size: 45,
                      )
                    : null,
              ),
            ),
          ),
          Positioned(
            top: 132,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF4AE45B),
                    Color(0xFF087A22),
                  ],
                ),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(
                  color: gold,
                  width: 2,
                ),
              ),
              child: Text(
                'LV$currentLevel',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            child: Text(
              widget.displayName,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget curtain() {
    return Container(
      width: 45,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF003C2A),
            Color(0xFF006C42),
            Color(0xFF002C20),
          ],
        ),
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(30),
        ),
      ),
    );
  }

  Widget levelBadges() {
    const labels = [
      'LV1-20',
      'LV21-40',
      'LV41-60',
      'LV61-80',
      'LV81-100',
    ];

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 18,
      runSpacing: 25,
      children: List.generate(5, (index) {
        final start = index * 20 + 1;
        final active = currentLevel >= start;

        return SizedBox(
          width: (MediaQuery.of(context).size.width - 72) / 3,
          height: 130,
          child: CustomPaint(
            painter: ShieldPainter(active),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '✦ LV$start ✦',
                  style: const TextStyle(
                    color: Color(0xFFFFE6A1),
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  labels[index],
                  style: TextStyle(
                    color: active
                        ? const Color(0xFFFFE58A)
                        : Colors.white54,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget upgradeRow(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFD6E1D3)),
          const SizedBox(width: 12),
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFFD6E1D3),
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  String formatNumber(int value) {
    if (value >= 1000000000) {
      return '${(value / 1000000000).toStringAsFixed(2)}B';
    }
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(2)}M';
    }
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}K';
    }
    return value.toString();
  }
}

class ShieldPainter extends CustomPainter {
  final bool active;

  const ShieldPainter(this.active);

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width / 2, 3)
      ..cubicTo(
        size.width * .72,
        15,
        size.width * .96,
        4,
        size.width * .96,
        28,
      )
      ..lineTo(size.width * .92, size.height * .78)
      ..cubicTo(
        size.width * .9,
        size.height * .91,
        size.width * .64,
        size.height * .91,
        size.width / 2,
        size.height - 3,
      )
      ..cubicTo(
        size.width * .36,
        size.height * .91,
        size.width * .1,
        size.height * .91,
        size.width * .08,
        size.height * .78,
      )
      ..lineTo(size.width * .04, 28)
      ..cubicTo(
        size.width * .04,
        4,
        size.width * .28,
        15,
        size.width / 2,
        3,
      )
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          colors: active
              ? const [
                  Color(0xFF8D0719),
                  Color(0xFF43000A),
                ]
              : const [
                  Color(0xFF503333),
                  Color(0xFF251919),
                ],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = const Color(0xFFFFC12E),
    );
  }

  @override
  bool shouldRepaint(covariant ShieldPainter oldDelegate) {
    return active != oldDelegate.active;
  }
}
