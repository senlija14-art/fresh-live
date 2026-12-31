
import 'package:flutter/material.dart';

class RoomMemberTile extends StatelessWidget {
  final String userName;
  final String? photoUrl;
  final String role;
  final bool isMuted;
  final bool isOnline;
  final VoidCallback? onTap;

  const RoomMemberTile({
    super.key,
    required this.userName,
    this.photoUrl,
    this.role = 'Member',
    this.isMuted = false,
    this.isOnline = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFFFD45C);

    return ListTile(
      onTap: onTap,
      leading: Stack(
        children: [
          CircleAvatar(
            radius: 23,
            backgroundColor: const Color(0xFF603A91),
            backgroundImage:
                photoUrl != null && photoUrl!.isNotEmpty
                    ? NetworkImage(photoUrl!)
                    : null,
            child: photoUrl == null || photoUrl!.isEmpty
                ? const Icon(Icons.person, color: Colors.white)
                : null,
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 11,
              height: 11,
              decoration: BoxDecoration(
                color: isOnline ? Colors.green : Colors.grey,
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFF24152F),
                  width: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
      title: Text(
        userName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
        ),
      ),
      subtitle: Text(
        role,
        style: const TextStyle(
          color: gold,
          fontSize: 11,
        ),
      ),
      trailing: isMuted
          ? const Icon(
              Icons.mic_off,
              color: Colors.redAccent,
              size: 20,
            )
          : const Icon(
              Icons.mic,
              color: Colors.greenAccent,
              size: 20,
            ),
    );
  }
}
