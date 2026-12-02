import 'package:flutter/material.dart';

class RoomSeat extends StatelessWidget {
  final int seatNumber;
  final String userName;
  final String userPhoto;
  final bool isOccupied;
  final bool isMuted;
  final bool isSelected;
  final VoidCallback onTap;

  const RoomSeat({
    super.key,
    required this.seatNumber,
    this.userName = '',
    this.userPhoto = '',
    this.isOccupied = false,
    this.isMuted = false,
    this.isSelected = false,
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
        width: 76,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: darkGreen,
                border: Border.all(
                  color: isSelected ? gold : mainGreen,
                  width: isSelected ? 3 : 2,
                ),
              ),
              child: ClipOval(
                child: isOccupied && userPhoto.isNotEmpty
                    ? Image.network(
                        userPhoto,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return _seatIcon();
                        },
                      )
                    : _seatIcon(),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              isOccupied
                  ? userName
                  : 'Seat $seatNumber',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (isOccupied && isMuted)
              const Icon(
                Icons.mic_off,
                color: gold,
                size: 13,
              ),
          ],
        ),
      ),
    );
  }

  Widget _seatIcon() {
    return Icon(
      isOccupied ? Icons.person : Icons.add,
      color: gold,
      size: 27,
    );
  }
}
