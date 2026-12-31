
import 'package:flutter/material.dart';

class RoomGiftAnimation extends StatelessWidget {
  final String giftName;
  final String? giftImageUrl;
  final String senderName;
  final String receiverName;
  final int quantity;

  const RoomGiftAnimation({
    super.key,
    required this.giftName,
    this.giftImageUrl,
    required this.senderName,
    required this.receiverName,
    this.quantity = 1,
  });

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFFFD45C);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF24152F).withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: gold.withValues(alpha: 0.7)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (giftImageUrl != null && giftImageUrl!.isNotEmpty)
            Image.network(
              giftImageUrl!,
              width: 48,
              height: 48,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) =>
                  const Icon(Icons.card_giftcard, color: gold, size: 40),
            )
          else
            const Icon(
              Icons.card_giftcard,
              color: gold,
              size: 40,
            ),
          const SizedBox(width: 9),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$senderName → $receiverName',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$giftName × $quantity',
                  style: const TextStyle(
                    color: gold,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
