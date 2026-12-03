
import 'package:flutter/material.dart';

const Color darkGreen = Color(0xFF001B12);
const Color mainGreen = Color(0xFF063323);
const Color brightGreen = Color(0xFF20D99A);

class AdorRoomScreen extends StatefulWidget {
  const AdorRoomScreen({super.key});

  @override
  State<AdorRoomScreen> createState() => _AdorRoomScreenState();
}

class _AdorRoomScreenState extends State<AdorRoomScreen> {
  int selectedTab = 0;
  final List<bool> micSeats = List.filled(8, false);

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
              // TOP PROFILE HEADER
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 25,
                            backgroundColor: brightGreen,
                            child: Icon(
                              Icons.person,
                              color: Colors.white,
                              size: 30,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                'আদর',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'ID: 1214267',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 18),
                          IconButton(
                            onPressed: () =>
                                showMessage('Room Information'),
                            icon: const Icon(
                              Icons.card_giftcard_outlined,
                              color: Colors.white,
                              size: 27,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.power_settings_new,
                        color: Colors.white,
                        size: 39,
                      ),
                    ),
                  ],
                ),
              ),

              // TROPHY AND COINS
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 25,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.emoji_events,
                      color: Colors.amber,
                      size: 30,
                    ),
                    const SizedBox(width: 25),
                    const Text(
                      '0',
                      style: TextStyle(
                        color: Colors.amber,
                        fontSize: 22,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: const Text(
                        '0',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),

              // EIGHT MICROPHONE SEATS
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: 8,
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisExtent: 105,
                    crossAxisSpacing: 5,
                    mainAxisSpacing: 5,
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
                        children: [
                          Container(
                            width: 78,
                            height: 78,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: micSeats[index]
                                  ? brightGreen.withOpacity(0.3)
                                  : Colors.white24,
                              border: Border.all(
                                color: micSeats[index]
                                    ? brightGreen
                                    : Colors.white38,
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              micSeats[index]
                                  ? Icons.mic
                                  : Icons.mic_none,
                              color: micSeats[index]
                                  ? brightGreen
                                  : Colors.white54,
                              size: 38,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            '${index + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),

              // CHAT TABS
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 25,
                  vertical: 5,
                ),
                child: Row(
                  children: [
                    tabButton('All', 0),
                    const SizedBox(width: 25),
                    tabButton('Message', 1),
                    const SizedBox(width: 25),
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
                        25, 15, 85, 10,
                      ),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          // WELCOME MESSAGE
                          Row(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              const CircleAvatar(
                                backgroundColor: brightGreen,
                                child: Icon(
                                  Icons.volume_up,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  color: Colors.black26,
                                  child: const Text(
                                    'Welcome to the room! The platform '
                                    'strictly prohibits minors from '
                                    'broadcasting or posting any content '
                                    'that endangers the safety of minors. '
                                    'Please respect each other and chat kindly!',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 22),

                          // USER INFORMATION
                          Row(
                            children: [
                              const CircleAvatar(
                                radius: 21,
                                backgroundColor: brightGreen,
                                child: Icon(
                                  Icons.person,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Text(
                                'আদর ♂',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 25),

                          // JOIN MESSAGE
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              color: Colors.black26,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'আদর joined the room',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                              ),
                            ),
                          ),

                          const SizedBox(height: 35),

                          const Text(
                            'Super Winner is heating up! Start '
                            'the game during the event and room '
                            'owners can also share 10% of the prize pool!',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // RIGHT SIDE GIFTS
                    Positioned(
                      right: 5,
                      top: 245,
                      child: Column(
                        children: [
                          const Text(
                            '🎁',
                            style: TextStyle(fontSize: 55),
                          ),
                          const SizedBox(height: 25),
                          const Text(
                            '💎',
                            style: TextStyle(fontSize: 45),
                          ),
                          ElevatedButton(
                            onPressed: () =>
                                showMessage('Treasure Chest'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepOrange,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('Open'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // BOTTOM CONTROL BAR
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.25),
                  border: const Border(
                    top: BorderSide(color: Colors.white10),
                  ),
                ),
                child: Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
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
          fontSize: 18,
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
        width: label == 'Hi' ? 85 : 52,
        height: 52,
        decoration: BoxDecoration(
          color: highlight
              ? brightGreen.withOpacity(0.25)
              : Colors.white12,
          shape: label == 'Hi'
              ? BoxShape.rectangle
              : BoxShape.circle,
          borderRadius: label == 'Hi'
              ? BorderRadius.circular(30)
              : null,
          border: Border.all(
            color: Colors.white24,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 27),
            if (label.isNotEmpty) ...[
              const SizedBox(width: 4),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
