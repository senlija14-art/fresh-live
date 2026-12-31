
import 'package:flutter/material.dart';

class RoomGiftPanel extends StatelessWidget {
  final List<RoomGiftItem> gifts;
  final String? selectedGiftId;
  final ValueChanged<RoomGiftItem> onGiftSelected;

  const RoomGiftPanel({
    super.key,
    required this.gifts,
    required this.onGiftSelected,
    this.selectedGiftId,
  });

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFFFD45C);

    if (gifts.isEmpty) {
      return const Center(
        child: Text(
          'No gifts available',
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: gifts.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 10,
        crossAxisSpacing: 8,
        childAspectRatio: 0.78,
      ),
      itemBuilder: (context, index) {
        final gift = gifts[index];
        final selected = gift.id == selectedGiftId;

        return InkWell(
          onTap: () => onGiftSelected(gift),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: selected
                  ? gold.withValues(alpha: 0.16)
                  : Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? gold : Colors.white24,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: gift.imageUrl != null &&
                          gift.imageUrl!.isNotEmpty
                      ? Image.network(
                          gift.imageUrl!,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) =>
                              const Icon(
                            Icons.card_giftcard,
                            color: gold,
                            size: 32,
                          ),
                        )
                      : const Icon(
                          Icons.card_giftcard,
                          color: gold,
                          size: 32,
                        ),
                ),
                const SizedBox(height: 5),
                Text(
                  gift.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${gift.coinPrice} Coins',
                  style: const TextStyle(
                    color: gold,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class RoomGiftItem {
  final String id;
  final String name;
  final String? imageUrl;
  final int coinPrice;

  const RoomGiftItem({
    required this.id,
    required this.name,
    this.imageUrl,
    required this.coinPrice,
  });
}
