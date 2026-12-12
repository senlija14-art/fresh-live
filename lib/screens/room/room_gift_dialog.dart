
import 'package:flutter/material.dart';
import '../../services/room_data_service.dart';

class RoomGiftDialog extends StatefulWidget {
  final String receiverId;
  final String receiverName;
  final String roomId;
  final BuildContext parentContext;
  final Future<void> Function()? onGiftSent;

  const RoomGiftDialog({
    super.key,
    required this.receiverId,
    required this.receiverName,
    required this.roomId,
    required this.parentContext,
    this.onGiftSent,
  });

  @override
  State<RoomGiftDialog> createState() => _RoomGiftDialogState();
}

class _RoomGiftDialogState extends State<RoomGiftDialog> {
  bool _sending = false;
  int? _selectedGift;

  final List<Map<String, dynamic>> _gifts = [
    {'name': 'Rose', 'emoji': '🌹', 'coins': 100},
    {'name': 'Heart', 'emoji': '❤️', 'coins': 500},
    {'name': 'Flower', 'emoji': '💐', 'coins': 1000},
    {'name': 'Love', 'emoji': '💝', 'coins': 2000},
    {'name': 'Diamond', 'emoji': '💎', 'coins': 5000},
    {'name': 'Crown', 'emoji': '👑', 'coins': 10000},
    {'name': 'Car', 'emoji': '🏎️', 'coins': 20000},
    {'name': 'Castle', 'emoji': '🏰', 'coins': 50000},
  ];

  Future<void> _sendGift() async {
    if (_selectedGift == null || _sending) return;

    final gift = _gifts[_selectedGift!];

    setState(() {
      _sending = true;
    });

    try {
      await RoomDataService.instance.sendGift(
        receiverId: widget.receiverId,
        roomId: widget.roomId,
        giftName: gift['name'].toString(),
        coinAmount: gift['coins'] as int,
      );

      if (!mounted) return;

      Navigator.of(context).pop();

      ScaffoldMessenger.of(widget.parentContext).showSnackBar(
        SnackBar(
          content: Text(
            '${gift['emoji']} ${gift['name']} গিফট পাঠানো হয়েছে!',
          ),
          backgroundColor: Colors.green,
        ),
      );

      await widget.onGiftSent?.call();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _sending = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('গিফট পাঠানো যায়নি: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFF063323),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      title: Column(
        children: [
          const Text(
            '🎁 Send Gift',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'To: ${widget.receiverName}',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 13,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _gifts.length,
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 0.85,
              ),
              itemBuilder: (context, index) {
                final gift = _gifts[index];
                final selected = _selectedGift == index;

                return InkWell(
                  onTap: _sending
                      ? null
                      : () {
                          setState(() {
                            _selectedGift = index;
                          });
                        },
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    decoration: BoxDecoration(
                      color: selected
                          ? Colors.green.withOpacity(0.35)
                          : Colors.white.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selected
                            ? Colors.greenAccent
                            : Colors.white24,
                        width: selected ? 2 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          gift['emoji'].toString(),
                          style: const TextStyle(fontSize: 27),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          gift['name'].toString(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${gift['coins']} 🪙',
                          style: const TextStyle(
                            color: Colors.amber,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 14),
            if (_selectedGift != null)
              Text(
                'গিফটের মূল্য: ${_gifts[_selectedGift!]['coins']} কয়েন',
                style: const TextStyle(
                  color: Colors.amber,
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _sending
              ? null
              : () => Navigator.of(context).pop(),
          child: const Text(
            'Cancel',
            style: TextStyle(color: Colors.white70),
          ),
        ),
        ElevatedButton(
          onPressed: _selectedGift == null || _sending
              ? null
              : _sendGift,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.green,
            foregroundColor: Colors.white,
          ),
          child: _sending
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Send Gift'),
        ),
      ],
    );
  }
}

Future<void> showRoomGiftDialog({
  required BuildContext context,
  required String receiverId,
  required String receiverName,
  required String roomId,
  Future<void> Function()? onGiftSent,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return RoomGiftDialog(
        receiverId: receiverId,
        receiverName: receiverName,
        roomId: roomId,
        parentContext: context,
        onGiftSent: onGiftSent,
      );
    },
  );
}

