
import 'package:flutter/material.dart';

class RoomSeatCountSelector extends StatelessWidget {
  final int selectedCount;
  final ValueChanged<int> onChanged;

  const RoomSeatCountSelector({
    super.key,
    required this.selectedCount,
    required this.onChanged,
  });

  static const List<int> seatCounts = [
    10,
    12,
    15,
    20,
    30,
  ];

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFFFD45C);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select Voice Seats',
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 9,
          runSpacing: 9,
          children: seatCounts.map((count) {
            final selected = selectedCount == count;

            return InkWell(
              onTap: () => onChanged(count),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 55,
                height: 45,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? gold.withValues(alpha: 0.2)
                      : Colors.white.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected ? gold : Colors.white24,
                    width: selected ? 2 : 1,
                  ),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    color: selected ? gold : Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
