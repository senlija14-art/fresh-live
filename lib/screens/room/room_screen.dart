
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

  bool isMuted = false;
  late List<String> seats;

  @override
  void initState() {
    super.initState();

    final count = [12, 15, 30].contains(widget.seatCount)
        ? widget.seatCount
        : 12;

    seats = List.generate(count, (index) => '');
    seats[0] = 'You';
  }

  void joinSeat(int index) {
    setState(() {
      if (seats[index].isEmpty) {
        seats[index] = 'You';
      } else if (seats[index] == 'You') {
        seats[index] = '';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: darkGreen,
      appBar: AppBar(
        backgroundColor: darkGreen,
        foregroundColor: Colors.white,
        title: Text(widget.roomName),
      ),
      body: Column(
        children: [
          const SizedBox(height: 15),
          Text(
            widget.roomName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: gold,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Host: You  •  Room Seats: ${seats.length}',
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 25),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(18),
              itemCount: seats.length,
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 12,
                mainAxisSpacing: 22,
                childAspectRatio: 0.8,
              ),
              itemBuilder: (context, index) {
                final occupied = seats[index].isNotEmpty;

                return GestureDetector(
                  onTap: () => joinSeat(index),
                  child: Column(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: occupied
                              ? mainGreen
                              : Colors.white12,
                          border: Border.all(
                            color: gold,
                            width: 2,
                          ),
                        ),
                        child: Icon(
                          occupied ? Icons.person : Icons.add,
                          color: occupied ? Colors.white : gold,
                          size: 30,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        occupied ? seats[index] : 'Seat ${index + 1}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 18,
            ),
            decoration: const BoxDecoration(
              color: Color(0xFF002D1C),
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(22),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _controlButton(
                  icon: isMuted ? Icons.mic_off : Icons.mic,
                  label: isMuted ? 'Unmute' : 'Mute',
                  onTap: () {
                    setState(() {
                      isMuted = !isMuted;
                    });
                  },
                ),
                _controlButton(
                  icon: Icons.card_giftcard,
                  label: 'Gift',
                  onTap: () {},
                ),
                _controlButton(
                  icon: Icons.people,
                  label: 'Members',
                  onTap: () {},
                ),
                _controlButton(
                  icon: Icons.exit_to_app,
                  label: 'Leave',
                  onTap: () {
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _controlButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            backgroundColor: mainGreen,
            child: Icon(icon, color: Colors.white),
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
}
