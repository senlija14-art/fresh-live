
import 'package:flutter/material.dart';

class RoomScreen extends StatefulWidget {
  final String roomName;
  final int seatCount;

  const RoomScreen({
    super.key,
    this.roomName = 'Fresh Live Room',
    this.seatCount = 12,
  });

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  static const Color darkGreen = Color(0xFF003D25);
  static const Color mainGreen = Color(0xFF008B45);
  static const Color gold = Color(0xFFFFD45C);

  late int totalSeats;

  bool micOn = true;
  bool speakerOn = true;
  bool isFollowing = false;
  int backgroundIndex = 0;

  final TextEditingController chatController = TextEditingController();

  final List<String?> seats = [];
  final List<String> messages = [
    'Welcome to Fresh Live!',
    'Everyone welcome!',
    'Enjoy the room ❤️',
  ];

  final List<String> backgrounds = [
    'Green',
    'Gold',
    'Night',
  ];

  @override
  void initState() {
    super.initState();

    totalSeats = [12, 15, 30].contains(widget.seatCount)
        ? widget.seatCount
        : 12;

    seats.addAll(List<String?>.filled(totalSeats, null));
    seats[0] = 'Host';
  }

  @override
  void dispose() {
    chatController.dispose();
    super.dispose();
  }

  Color get roomColor {
    if (backgroundIndex == 1) {
      return const Color(0xFF493719);
    }
    if (backgroundIndex == 2) {
      return const Color(0xFF101B2D);
    }
    return darkGreen;
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: mainGreen,
      ),
    );
  }

  void sendMessage() {
    final message = chatController.text.trim();

    if (message.isEmpty) return;

    setState(() {
      messages.add('You: $message');
      chatController.clear();
    });
  }

  void takeSeat(int index) {
    setState(() {
      if (seats[index] == 'You') {
        seats[index] = null;
      } else if (seats[index] == null) {
        for (int i = 0; i < seats.length; i++) {
          if (seats[i] == 'You') seats[i] = null;
        }
        seats[index] = 'You';
      } else {
        showMessage('এই সিটটি আগে থেকেই নেওয়া হয়েছে');
      }
    });
  }

  void openMembers() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF073E2B),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Room Members',
                  style: TextStyle(
                    color: gold,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 15),
                memberTile('Host', 'Room Owner'),
                memberTile('You', 'Member'),
                memberTile('Guest 01', 'Member'),
                memberTile('Guest 02', 'Member'),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget memberTile(String name, String role) {
    return ListTile(
      leading: const CircleAvatar(
        backgroundColor: gold,
        child: Icon(Icons.person, color: darkGreen),
      ),
      title: Text(name, style: const TextStyle(color: Colors.white)),
      subtitle: Text(role, style: const TextStyle(color: Colors.white70)),
      trailing: PopupMenuButton<String>(
        icon: const Icon(Icons.more_vert, color: Colors.white),
        onSelected: (value) {
          showMessage('$name - $value');
        },
        itemBuilder: (context) => const [
          PopupMenuItem(value: 'Mute', child: Text('Mute')),
          PopupMenuItem(value: 'Remove', child: Text('Remove')),
          PopupMenuItem(value: 'Make Admin', child: Text('Make Admin')),
        ],
      ),
    );
  }

  void openRoomSettings() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF073E2B),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Room Settings',
                  style: TextStyle(
                    color: gold,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.event_seat, color: gold),
                  title: const Text(
                    'Change Seat Count',
                    style: TextStyle(color: Colors.white),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    changeSeatCount();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.image, color: gold),
                  title: const Text(
                    'Change Room Background',
                    style: TextStyle(color: Colors.white),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    changeBackground();
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.lock, color: gold),
                  title: const Text(
                    'Room Privacy',
                    style: TextStyle(color: Colors.white),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    showMessage('Privacy settings selected');
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void changeSeatCount() {
    showModalBottomSheet(
      context: context,
      backgroundColor: darkGreen,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [12, 15, 30].map((count) {
              return ListTile(
                title: Text(
                  '$count Seats',
                  style: const TextStyle(color: Colors.white),
                ),
                onTap: () {
                  setState(() {
                    totalSeats = count;
                    seats
                      ..clear()
                      ..addAll(List<String?>.filled(count, null));
                    seats[0] = 'Host';
                  });
                  Navigator.pop(context);
                },
              );
            }).toList(),
          ),
        );
      },
    );
  }

  void changeBackground() {
    showModalBottomSheet(
      context: context,
      backgroundColor: darkGreen,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(backgrounds.length, (index) {
              return ListTile(
                leading: const Icon(Icons.wallpaper, color: gold),
                title: Text(
                  backgrounds[index],
                  style: const TextStyle(color: Colors.white),
                ),
                onTap: () {
                  setState(() => backgroundIndex = index);
                  Navigator.pop(context);
                },
              );
            }),
          ),
        );
      },
    );
  }

  void openOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF073E2B),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                optionButton(Icons.settings, 'Settings', openRoomSettings),
                optionButton(Icons.people, 'Members', openMembers),
                optionButton(Icons.wallpaper, 'Background', changeBackground),
                optionButton(Icons.person_add, 'Invite', () {
                  Navigator.pop(context);
                  showMessage('Invite option selected');
                }),
                optionButton(Icons.flag, 'Report', () {
                  Navigator.pop(context);
                  showMessage('Report option selected');
                }),
                optionButton(Icons.share, 'Share', () {
                  Navigator.pop(context);
                  showMessage('Share option selected');
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget optionButton(
    IconData icon,
    String label,
    VoidCallback onTap,
  ) {
    return SizedBox(
      width: 95,
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: gold.withOpacity(0.15),
              child: Icon(icon, color: gold),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  Widget seatItem(int index) {
    final name = seats[index];
    final occupied = name != null;

    return InkWell(
      onTap: () => takeSeat(index),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: occupied
              ? gold.withOpacity(0.15)
              : Colors.white.withOpacity(0.07),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: occupied ? gold : Colors.white24,
          ),
        ),
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: occupied ? gold : Colors.white12,
              child: Icon(
                occupied ? Icons.person : Icons.add,
                color: occupied ? darkGreen : Colors.white70,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              occupied ? name : 'Seat ${index + 1}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget actionButton(
    IconData icon,
    String label,
    VoidCallback onTap, {
    bool active = false,
  }) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: active ? gold : Colors.white12,
            child: Icon(
              icon,
              color: active ? darkGreen : Colors.white,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final columns = totalSeats == 30 ? 5 : 3;

    return Scaffold(
      backgroundColor: roomColor,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(
                            Icons.arrow_back,
                            color: Colors.white,
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.roomName,
                                style: const TextStyle(
                                  color: gold,
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const Text(
                                'Fresh Live • Voice Room',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            setState(() => isFollowing = !isFollowing);
                          },
                          icon: Icon(
                            isFollowing
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: gold,
                          ),
                        ),
                        IconButton(
                          onPressed: openOptions,
                          icon: const Icon(
                            Icons.more_horiz,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF087B45), Color(0xFF003D25)],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: gold.withOpacity(0.5)),
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 25,
                            backgroundColor: gold,
                            child: Icon(Icons.workspace_premium,
                                color: darkGreen, size: 30),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ROOM KING',
                                  style: TextStyle(
                                    color: gold,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                Text(
                                  'Host • Room Owner',
                                  style: TextStyle(color: Colors.white70),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.emoji_events,
                              color: gold, size: 30),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'ROOM SEATS',
                          style: TextStyle(
                            color: gold,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          '${seats.where((s) => s != null).length}/$totalSeats',
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: totalSeats,
                      gridDelegate:
                          SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: 9,
                        crossAxisSpacing: 9,
                        childAspectRatio: 0.95,
                      ),
                      itemBuilder: (context, index) => seatItem(index),
                    ),

                    const SizedBox(height: 18),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'ROOM CHAT',
                            style: TextStyle(
                              color: gold,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ...messages.take(8).map(
                            (message) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Text(
                                message,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: chatController,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: InputDecoration(
                                    hintText: 'Write a message...',
                                    hintStyle: const TextStyle(
                                      color: Colors.white54,
                                    ),
                                    filled: true,
                                    fillColor: Colors.white10,
                                    contentPadding:
                                        const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(25),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                  onSubmitted: (_) => sendMessage(),
                                ),
                              ),
                              IconButton(
                                onPressed: sendMessage,
                                icon: const Icon(Icons.send, color: gold),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 15),

                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 18,
                      runSpacing: 15,
                      children: [
                        optionButton(Icons.people, 'Members', openMembers),
                        optionButton(Icons.card_giftcard, 'Gifts', () {
                          showMessage('Gift panel will be connected later');
                        }),
                        optionButton(Icons.person_add, 'Invite', () {
                          showMessage('Invite option selected');
                        }),
                        optionButton(Icons.settings, 'Settings',
                            openRoomSettings),
                        optionButton(Icons.wallpaper, 'Theme',
                            changeBackground),
                        optionButton(Icons.more_horiz, 'More', openOptions),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              decoration: const BoxDecoration(
                color: Color(0xFF002B1B),
                border: Border(
                  top: BorderSide(color: Colors.white12),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  actionButton(
                    micOn ? Icons.mic : Icons.mic_off,
                    'Mic',
                    () => setState(() => micOn = !micOn),
                    active: micOn,
                  ),
                  actionButton(
                    speakerOn ? Icons.volume_up : Icons.volume_off,
                    'Speaker',
                    () => setState(() => speakerOn = !speakerOn),
                    active: speakerOn,
                  ),
                  actionButton(
                    Icons.card_giftcard,
                    'Gift',
                    () => showMessage('Gift panel will be connected later'),
                  ),
                  actionButton(
                    Icons.people,
                    'Members',
                    openMembers,
                  ),
                  actionButton(
                    Icons.exit_to_app,
                    'Leave',
                    () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
