
import 'package:flutter/material.dart';

class RoomInfoCard extends StatelessWidget {
  final String roomName;
  final String roomId;
  final String category;
  final String ownerName;
  final String description;
  final String? coverImageUrl;

  const RoomInfoCard({
    super.key,
    required this.roomName,
    required this.roomId,
    required this.category,
    required this.ownerName,
    this.description = '',
    this.coverImageUrl,
  });

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFFFD45C);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: const Color(0xFF24152F),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: gold.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (coverImageUrl != null &&
              coverImageUrl!.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                coverImageUrl!,
                height: 110,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    const SizedBox.shrink(),
              ),
            ),
          if (coverImageUrl != null &&
              coverImageUrl!.isNotEmpty)
            const SizedBox(height: 10),
          Text(
            roomName,
            style: const TextStyle(
              color: gold,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 7),
          _infoRow(Icons.tag, 'Room ID', roomId),
          _infoRow(Icons.category, 'Category', category),
          _infoRow(Icons.person, 'Owner', ownerName),
          if (description.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              description,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(
    IconData icon,
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Row(
        children: [
          Icon(
            icon,
            color: const Color(0xFFFFD45C),
            size: 15,
          ),
          const SizedBox(width: 7),
          Text(
            '$label: ',
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 11,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
