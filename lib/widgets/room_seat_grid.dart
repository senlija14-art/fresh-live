
import 'package:flutter/material.dart';
import 'room_seat_widget.dart';

class RoomSeatGrid extends StatelessWidget {
  final int seatCount;
  final Map<int, RoomSeatData> occupiedSeats;
  final ValueChanged<int>? onSeatTap;

  const RoomSeatGrid({
    super.key,
    required this.seatCount,
    this.occupiedSeats = const {},
    this.onSeatTap,
  });

  static const List<int> allowedSeatCounts = [
    10,
    12,
    15,
    20,
    30,
  ];

  @override
  Widget build(BuildContext context) {
    final count = allowedSeatCounts.contains(seatCount)
        ? seatCount
        : 12;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: count,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 5,
        mainAxisSpacing: 14,
        crossAxisSpacing: 5,
        childAspectRatio: 0.78,
      ),
      itemBuilder: (context, index) {
        final seat = occupiedSeats[index];

        return RoomSeatWidget(
          seatNumber: index + 1,
          userName: seat?.userName,
          photoUrl: seat?.photoUrl,
          isOccupied: seat != null,
          isSpeaking: seat?.isSpeaking ?? false,
          isMuted: seat?.isMuted ?? false,
          onTap: () => onSeatTap?.call(index),
        );
      },
    );
  }
}

class RoomSeatData {
  final String userName;
  final String? photoUrl;
  final bool isSpeaking;
  final bool isMuted;

  const RoomSeatData({
    required this.userName,
    this.photoUrl,
    this.isSpeaking = false,
    this.isMuted = false,
  });
}
