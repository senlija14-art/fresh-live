import 'package:flutter/material.dart';

class RoomCard extends StatelessWidget {
  final String roomName;
  final String hostName;
  final String country;
  final int memberCount;
  final String coverUrl;
  final VoidCallback onTap;

  const RoomCard({
    super.key,
    required this.roomName,
    required this.hostName,
    required this.country,
    required this.memberCount,
    this.coverUrl = '',
    required this.onTap,
  });

  static const Color darkGreen = Color(0xFF003D25);
  static const Color mainGreen = Color(0xFF008B45);
  static const Color gold = Color(0xFFFFD45C);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: darkGreen,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: gold.withOpacity(0.5),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(15),
                ),
                child: coverUrl.isNotEmpty
                    ? Image.network(
                        coverUrl,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return _placeholder();
                        },
                      )
                    : _placeholder(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    roomName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Host: $hostName',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.people,
                        color: gold,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$memberCount',
                        style: const TextStyle(
                          color: gold,
                          fontSize: 12,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        country,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      width: double.infinity,
      color: mainGreen,
      alignment: Alignment.center,
      child: const Icon(
        Icons.mic,
        color: gold,
        size: 42,
      ),
    );
  }
}
