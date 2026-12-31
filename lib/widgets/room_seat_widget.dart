
import 'package:flutter/material.dart';

class RoomSeatWidget extends StatelessWidget {
  final int seatNumber;
  final String? userName;
  final String? photoUrl;
  final bool isOccupied;
  final bool isSpeaking;
  final bool isMuted;
  final VoidCallback? onTap;

  const RoomSeatWidget({
    super.key,
    required this.seatNumber,
    this.userName,
    this.photoUrl,
    this.isOccupied = false,
    this.isSpeaking = false,
    this.isMuted = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFFFD45C);
    const purple = Color(0xFF603A91);

    final speaking = isOccupied && isSpeaking;

    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: speaking
                    ? const Color(0xFF20D99A)
                    : isOccupied
                        ? gold
                        : Colors.white38,
                width: speaking ? 3 : 2,
              ),
              boxShadow: speaking
                  ? [
                      BoxShadow(
                        color: const Color(0xFF20D99A)
                            .withValues(alpha: 0.65),
                        blurRadius: 12,
                        spreadRadius: 2,
                      ),
                    ]
                  : [],
            ),
            child: ClipOval(
              child: isOccupied
                  ? _buildAvatar()
                  : Container(
                      color: purple.withValues(alpha: 0.35),
                      child: const Icon(
                        Icons.mic_none,
                        color: gold,
                        size: 27,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            isOccupied
                ? (userName?.trim().isNotEmpty == true
                    ? userName!
                    : 'User')
                : 'Seat $seatNumber',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (isOccupied && isMuted)
            const Icon(
              Icons.mic_off,
              color: Colors.redAccent,
              size: 13,
            ),
        ],
      ),
    );
  }

  Widget _buildAvatar() {
    if (photoUrl != null && photoUrl!.trim().isNotEmpty) {
      return Image.network(
        photoUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _defaultAvatar(),
      );
    }

    return _defaultAvatar();
  }

  Widget _defaultAvatar() {
    return Container(
      color: const Color(0xFF38234F),
      child: const Icon(
        Icons.person,
        color: Colors.white70,
        size: 30,
      ),
    );
  }
}
