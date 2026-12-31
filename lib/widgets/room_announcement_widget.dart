
import 'package:flutter/material.dart';

class RoomAnnouncementWidget extends StatelessWidget {
  final String title;
  final String message;
  final String authorName;
  final bool isPinned;
  final VoidCallback? onTap;

  const RoomAnnouncementWidget({
    super.key,
    required this.title,
    required this.message,
    required this.authorName,
    this.isPinned = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFFFD45C);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF38234F).withValues(alpha: 0.95),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: gold.withValues(alpha: 0.65),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.campaign,
                  color: gold,
                  size: 19,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      color: gold,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (isPinned)
                  const Icon(
                    Icons.push_pin,
                    color: gold,
                    size: 16,
                  ),
              ],
            ),
            const SizedBox(height: 7),
            Text(
              message,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              'By $authorName',
              style: const TextStyle(
                color: Colors.white60,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
