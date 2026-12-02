import 'package:flutter/material.dart';

class RoomHeader extends StatelessWidget {
  final String roomName;
  final String hostName;
  final int memberCount;
  final VoidCallback onBack;
  final VoidCallback? onMore;

  const RoomHeader({
    super.key,
    required this.roomName,
    required this.hostName,
    required this.memberCount,
    required this.onBack,
    this.onMore,
  });

  static const Color darkGreen = Color(0xFF003D25);
  static const Color gold = Color(0xFFFFD45C);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 12,
      ),
      color: darkGreen,
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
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
                  roomName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: gold,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Host: $hostName',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.people,
            color: gold,
            size: 18,
          ),
          const SizedBox(width: 5),
          Text(
            '$memberCount',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
            ),
          ),
          if (onMore != null)
            IconButton(
              onPressed: onMore,
              icon: const Icon(
                Icons.more_vert,
                color: Colors.white,
              ),
            ),
        ],
      ),
    );
  }
}
