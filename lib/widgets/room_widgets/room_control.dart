import 'package:flutter/material.dart';

class RoomControl extends StatelessWidget {
  final bool isMuted;
  final bool isHost;
  final VoidCallback onMuteTap;
  final VoidCallback onMoreTap;
  final VoidCallback onLeaveTap;

  const RoomControl({
    super.key,
    required this.isMuted,
    this.isHost = false,
    required this.onMuteTap,
    required this.onMoreTap,
    required this.onLeaveTap,
  });

  static const Color darkGreen = Color(0xFF003D25);
  static const Color gold = Color(0xFFFFD45C);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 18,
        vertical: 14,
      ),
      color: darkGreen,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _controlButton(
            icon: isMuted ? Icons.mic_off : Icons.mic,
            label: isMuted ? 'Unmute' : 'Mute',
            onTap: onMuteTap,
          ),
          if (isHost)
            _controlButton(
              icon: Icons.settings,
              label: 'Manage',
              onTap: onMoreTap,
            ),
          _controlButton(
            icon: Icons.more_horiz,
            label: 'More',
            onTap: onMoreTap,
          ),
          _controlButton(
            icon: Icons.call_end,
            label: 'Leave',
            color: Colors.redAccent,
            onTap: onLeaveTap,
          ),
        ],
      ),
    );
  }

  Widget _controlButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color color = gold,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 23,
            backgroundColor: Colors.white12,
            child: Icon(
              icon,
              color: color,
              size: 23,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}
