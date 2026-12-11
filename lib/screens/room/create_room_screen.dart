
import 'package:flutter/material.dart';

class CreateRoomScreen extends StatefulWidget {
  const CreateRoomScreen({super.key});

  @override
  State<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends State<CreateRoomScreen> {
  static const Color darkGreen = Color(0xFF003D25);
  static const Color mainGreen = Color(0xFF008B45);
  static const Color gold = Color(0xFFFFD45C);

  final TextEditingController roomNameController =
      TextEditingController();

  String selectedCategory = 'আড্ডা';
  int selectedSeats = 12;
  bool isPrivate = false;

  final List<String> categories = [
    'আড্ডা',
    'গানের আসর',
    'গেম',
    'বন্ধুত্ব',
    'অন্যান্য',
  ];

  @override
  void dispose() {
    roomNameController.dispose();
    super.dispose();
  }

  void createRoom() {
    final roomName = roomNameController.text.trim();

    if (roomName.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('রুমের নাম কমপক্ষে ৩ অক্ষরের হতে হবে'),
        ),
      );
      return;
    }

    final String roomID =
        'room_${DateTime.now().microsecondsSinceEpoch}';

    final Map<String, dynamic> roomData = {
      'name': roomName,
      'roomID': roomID,
      'category': selectedCategory,
      'seats': selectedSeats,
      'isPrivate': isPrivate,
      'host': 'You',
      'isHost': true,
    };

    Navigator.pop(context, roomData);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FBF6),
      appBar: AppBar(
        title: const Text('Create Room'),
        backgroundColor: darkGreen,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(
              child: Icon(
                Icons.meeting_room,
                size: 75,
                color: mainGreen,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Room Name',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: darkGreen,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: roomNameController,
              maxLength: 30,
              decoration: InputDecoration(
                hintText: 'Enter your room name',
                prefixIcon: const Icon(
                  Icons.edit,
                  color: mainGreen,
                ),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Room Category',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: darkGreen,
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: selectedCategory,
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                prefixIcon: const Icon(
                  Icons.category,
                  color: mainGreen,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: categories.map((category) {
                return DropdownMenuItem<String>(
                  value: category,
                  child: Text(category),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    selectedCategory = value;
                  });
                }
              },
            ),
            const SizedBox(height: 24),
            const Text(
              'Number of Seats',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: darkGreen,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [12, 15, 30].map((seatCount) {
                final selected = selectedSeats == seatCount;

                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        backgroundColor:
                            selected ? mainGreen : Colors.white,
                        foregroundColor:
                            selected ? Colors.white : darkGreen,
                        side: BorderSide(
                          color: selected ? gold : mainGreen,
                          width: 1.5,
                        ),
                        padding: const EdgeInsets.symmetric(
                          vertical: 16,
                        ),
                      ),
                      onPressed: () {
                        setState(() {
                          selectedSeats = seatCount;
                        });
                      },
                      child: Text('$seatCount Seats'),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: SwitchListTile(
                title: const Text(
                  'Private Room',
                  style: TextStyle(
                    color: darkGreen,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: const Text(
                  'Private room option',
                ),
                secondary: const Icon(
                  Icons.lock,
                  color: mainGreen,
                ),
                value: isPrivate,
                activeColor: mainGreen,
                onChanged: (value) {
                  setState(() {
                    isPrivate = value;
                  });
                },
              ),
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: createRoom,
                icon: const Icon(Icons.add_circle),
                label: const Text(
                  'Create Room',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: mainGreen,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
