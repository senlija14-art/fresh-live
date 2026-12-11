
import 'package:flutter/material.dart';

const Color darkGreen = Color(0xFF001B12);
const Color mainGreen = Color(0xFF063323);
const Color brightGreen = Color(0xFF20D99A);

class RoomScreen extends StatefulWidget {
  final String roomName;
  final int seatCount;

  const RoomScreen({
    super.key,
    this.roomName = 'Fresh Live',
    this.seatCount = 8,
  });

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  int selectedTab = 0;
  late List<bool> micSeats;

  @override
  void initState() {
    super.initState();
    final int count = widget.seatCount.clamp(1, 30).toInt();
    micSeats = List<bool>.filled(count, false);
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: mainGreen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int rows = (micSeats.length / 4).ceil();
    final double seatGridHeight =
        (rows * 72.0).clamp(72.0, 250.0).toDouble();

    return Scaffold(
      backgroundColor: darkGreen,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF071C13),
              Color(0xFF00150D),
              Color(0xFF002418),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // SMALL TOP HEADER
              Padding(
                padding: const EdgeInsets.fromLTRB(9, 7, 7, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.16),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            const CircleAvatar(
                              radius: 20,
                              backgroundColor: brightGreen,
                              child: Icon(
                                Icons.person,
                                color: Colors.white,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.roomName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Live Voice Room',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              constraints: const BoxConstraints(
                                minWidth: 34,
                                minHeight: 34,
                              ),
                              padding: EdgeInsets.zero,
                              onPressed: () =>
                                  showMessage('Room Information'),
                              icon: const Icon(
                                Icons.card_giftcard_outlined,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    IconButton(
                      constraints: const BoxConstraints(
                        minWidth: 38,
                        minHeight: 38,
                      ),
                      padding: EdgeInsets.zero,
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.power_settings_new,
                        color: Colors.white,
                        size: 27,
                      ),
                    ),
                  ],
                ),
              ),

              // SMALL TROPHY AND COINS
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 5,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.emoji_events,
                      color: Colors.amber,
                      size: 23,
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      '0',
                      style: TextStyle(
                        color: Colors.amber,
                        fontSize: 18,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        '0',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // SMALL MICROPHONE SEATS
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: SizedBox(
                  height: seatGridHeight,
                  child: GridView.builder(
                    padding: EdgeInsets.zero,
                    itemCount: micSeats.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisExtent: 72,
                      crossAxisSpacing: 3,
                      mainAxisSpacing: 0,
                    ),
                    itemBuilder: (context, index) {
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            micSeats[index] = !micSeats[index];
                          });

                          showMessage(
                            'Seat ${index + 1} selected',
                          );
                        },
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: micSeats[index]
                                    ? brightGreen.withOpacity(0.3)
                                    : Colors.white24,
                                border: Border.all(
                                  color: micSeats[index]
                                      ? brightGreen
                                      : Colors.white38,
                                  width: 1.5,
                                ),
                              ),
                              child: Icon(
                                micSeats[index]
                                    ? Icons.mic
                                    : Icons.mic_none,
                                color: micSeats[index]
                                    ? brightGreen
                                    : Colors.white70,
                                size: 25,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${index + 1}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),

              // SMALL CHAT TABS
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 3,
                ),
                child: Row(
                  children: [
                    tabButton('All', 0),
                    const SizedBox(width: 20),
                    tabButton('Message', 1),
                    const SizedBox(width: 20),
                    tabButton('Gift', 2),
                  ],
                ),
              ),

              // CHAT AREA
              Expanded(
                child: Stack(
                  children: [
                    SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        14, 10, 65, 8,
                      ),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              const CircleAvatar(
                                radius: 19,
                                backgroundColor: brightGreen,
                                child: Icon(
                                  Icons.volume_up,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(9),
                                  decoration: BoxDecoration(
                                    color: Colors.black26,
                                    borderRadius:
                                        BorderRadius.circular(9),
                                  ),
                                  child: const Text(
                                    'Welcome to Fresh Live! '
                                    'Please respect each other '
                                    'and chat kindly!',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 13,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          const Row(
                            children: [
                              CircleAvatar(
                                radius: 17,
                                backgroundColor: brightGreen,
                                child: Icon(
                                  Icons.person,
                                  color: Colors.white,
                                  size: 19,
                                ),
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Fresh Live Host',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 15),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.black26,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Text(
                              'A user joined the room',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'Enjoy your time in Fresh Live!',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // RIGHT SIDE GIFTS
                    Positioned(
                      right: 3,
                      top: 75,
                      child: Column(
                        children: [
                          const Text(
                            '🎁',
                            style: TextStyle(fontSize: 34),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            '💎',
                            style: TextStyle(fontSize: 30),
                          ),
                          const SizedBox(height: 5),
                          ElevatedButton(
                            onPressed: () =>
                                showMessage('Treasure Chest'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepOrange,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'Open',
                              style: TextStyle(fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // SMALL BOTTOM CONTROL BAR
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.25),
                  border: const Border(
                    top: BorderSide(color: Colors.white10),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    bottomButton(
                      Icons.sentiment_satisfied_alt,
                      'Hi',
                      () => showMessage('Hello!'),
                    ),
                    bottomButton(
                      Icons.chat,
                      '',
                      () => showMessage('Chat'),
                    ),
                    bottomButton(
                      Icons.sports_esports,
                      '',
                      () => showMessage('Games'),
                    ),
                    bottomButton(
                      Icons.card_giftcard,
                      '',
                      () => showMessage('Gifts'),
                      highlight: true,
                    ),
                    bottomButton(
                      Icons.volume_up,
                      '',
                      () => showMessage('Sound'),
                    ),
                    bottomButton(
                      Icons.apps,
                      '',
                      () => showMessage('More Options'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget tabButton(String title, int index) {
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedTab = index;
        });
      },
      child: Text(
        title,
        style: TextStyle(
          color: selectedTab == index
              ? Colors.white
              : Colors.white60,
          fontSize: 15,
          fontWeight: selectedTab == index
              ? FontWeight.bold
              : FontWeight.normal,
        ),
      ),
    );
  }

  Widget bottomButton(
    IconData icon,
    String label,
    VoidCallback onTap, {
    bool highlight = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: label == 'Hi' ? 62 : 39,
        height: 39,
        decoration: BoxDecoration(
          color: highlight
              ? brightGreen.withOpacity(0.25)
              : Colors.white12,
          shape: label == 'Hi'
              ? BoxShape.rectangle
              : BoxShape.circle,
          borderRadius: label == 'Hi'
              ? BorderRadius.circular(25)
              : null,
          border: Border.all(color: Colors.white24),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 20),
            if (label.isNotEmpty) ...[
              const SizedBox(width: 2),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
