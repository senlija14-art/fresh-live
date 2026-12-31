
import 'package:flutter/material.dart';

class RoomChatBubble extends StatelessWidget {
  final String userName;
  final String message;
  final String? photoUrl;
  final String? time;
  final bool isOwner;
  final bool isSystem;

  const RoomChatBubble({
    super.key,
    required this.userName,
    required this.message,
    this.photoUrl,
    this.time,
    this.isOwner = false,
    this.isSystem = false,
  });

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFFFD45C);

    if (isSystem) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              message,
              style: const TextStyle(
                color: gold,
                fontSize: 11,
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 15,
            backgroundColor: const Color(0xFF603A91),
            backgroundImage:
                photoUrl != null && photoUrl!.isNotEmpty
                    ? NetworkImage(photoUrl!)
                    : null,
            child: photoUrl == null || photoUrl!.isEmpty
                ? const Icon(
                    Icons.person,
                    color: Colors.white,
                    size: 17,
                  )
                : null,
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          userName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isOwner ? gold : Colors.white70,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      if (isOwner) ...[
                        const SizedBox(width: 5),
                        const Text(
                          'OWNER',
                          style: TextStyle(
                            color: gold,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    message,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                    ),
                  ),
                  if (time != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      time!,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 9,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
