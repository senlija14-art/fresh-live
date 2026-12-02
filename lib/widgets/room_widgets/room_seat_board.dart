import 'package:flutter/material.dart';
import 'room_seat.dart';

class RoomSeatBoard extends StatelessWidget {
  final int seatCount;
  final List<int> occupiedSeats;
  final ValueChanged<int> onSeatTap;

  const RoomSeatBoard({
    super.key,
    this.seatCount = 12,
    this.occupiedSeats = const [],
    required this.onSeatTap,
  });

  @override
  Widget build(BuildContext context) {
    final validSeatCount = [12, 15, 30].contains(seatCount)
        ? seatCount
        : 12;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(12),
      itemCount: validSeatCount,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 18,
        crossAxisSpacing: 8,
        childAspectRatio: 0.85,
      ),
      itemBuilder: (context, index) {
        final seatNumber = index + 1;
        final isOccupied = occupiedSeats.contains(seatNumber);

        return Center(
          child: RoomSeat(
            seatNumber: seatNumber,
            isOccupied: isOccupied,
            userName: isOccupied ? 'User $seatNumber' : '',
            onTap: () => onSeatTap(seatNumber),
          ),
        );
      },
    );
  }
}
