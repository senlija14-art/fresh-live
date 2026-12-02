import 'package:flutter/material.dart';

class MyRoomItem extends StatelessWidget {
  final String roomName;
  final String imageUrl;
  final bool isMyRoom;
  final VoidCallback onTap;

  const MyRoomItem({
    super.key,
    required this.roomName,
    this.imageUrl = '',
    this.isMyRoom = false,
    required this.onTap,
  });

  static const Color darkGreen = Color(0xFF003D25);
  static const Color mainGreen = Color(0xFF008B45);
  static const Color gold = Color(0xFFFFD45C);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 75,
        child: Column(
          children: [
            Container(
              width: 58,
              height: 58,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: gold,
                  width: 2,
                ),
              ),
              child: ClipOval(
                child: imageUrl.isNotEmpty
                    ? Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return _placeholder();
                        },
                      )
                    : _placeholder(),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              roomName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: darkGreen,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (isMyRoom)
              const Text(
                'My Room',
                style: TextStyle(
                  color: mainGreen,
                  fontSize: 9,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: mainGreen,
      alignment: Alignment.center,
      child: const Icon(
        Icons.mic,
        color: gold,
        size: 25,
      ),
    );
  }
}
