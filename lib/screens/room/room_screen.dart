
Future<void> _openGiftDialog() async {
  final currentUserId = RoomDataService.instance.currentUserId;

  if (currentUserId == null) {
    showMessage('প্রথমে লগইন করুন।');
    return;
  }

  final recipients = _seatProfiles.values.where((profile) {
    final id = profile['user_id']?.toString();
    return id != null && id != currentUserId;
  }).toList();

  if (recipients.isEmpty) {
    showMessage('গিফট পাঠানোর জন্য রুমে অন্য কাউকে সিটে বসতে হবে।');
    return;
  }

  String? selectedReceiver = recipients.first['user_id'].toString();
  String selectedGift = 'Rose';
  int selectedCoins = 10;
  bool sending = false;

  await showDialog(
    context: context,
    barrierDismissible: !sending,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, dialogSetState) {
          return AlertDialog(
            backgroundColor: mainGreen,
            title: const Text(
              '🎁 Send Gift',
              style: TextStyle(color: Colors.white),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'কাকে গিফট পাঠাবেন?',
                    style: TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: selectedReceiver,
                    dropdownColor: mainGreen,
                    decoration: const InputDecoration(
                      filled: true,
                      fillColor: Colors.white12,
                    ),
                    style: const TextStyle(color: Colors.white),
                    items: recipients.map((profile) {
                      final id = profile['user_id'].toString();
                      final name =
                          (profile['display_name'] ?? 'User').toString();

                      return DropdownMenuItem<String>(
                        value: id,
                        child: Text(
                          name,
                          style: const TextStyle(color: Colors.white),
                        ),
                      );
                    }).toList(),
                    onChanged: sending
                        ? null
                        : (value) {
                            dialogSetState(() {
                              selectedReceiver = value;
                            });
                          },
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'গিফট নির্বাচন করুন',
                    style: TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 10),
                  ...[
                    ['🌹 Rose', 'Rose', 10],
                    ['❤️ Heart', 'Heart', 100],
                    ['👑 Crown', 'Crown', 500],
                    ['💎 Diamond', 'Diamond', 1000],
                  ].map((gift) {
                    final name = gift[1] as String;
                    final coins = gift[2] as int;

                    return RadioListTile<int>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      activeColor: brightGreen,
                      title: Text(
                        '${gift[0]}  -  $coins Coins',
                        style: const TextStyle(color: Colors.white),
                      ),
                      value: coins,
                      groupValue: selectedCoins,
                      onChanged: sending
                          ? null
                          : (value) {
                              dialogSetState(() {
                                selectedGift = name;
                                selectedCoins = value!;
                              });
                            },
                    );
                  }),
                  const SizedBox(height: 8),
                  Text(
                    'আপনার কয়েন: $_displayCoins',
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
                onPressed: sending
                    ? null
                    : () => Navigator.pop(dialogContext),
                child: const Text(
                  'বন্ধ করুন',
                  style: TextStyle(color: Colors.white70),
                ),
              ),
              ElevatedButton(
                onPressed: sending
                    ? null
                    : () async {
                        if (selectedReceiver == null) return;

                        dialogSetState(() {
                          sending = true;
                        });

                        try {
                          final result =
                              await RoomDataService.instance.sendGift(
                            receiverId: selectedReceiver!,
                            roomId: _roomID,
                            giftName: selectedGift,
                            coinAmount: selectedCoins,
                          );

                          if (!mounted) return;

                          Navigator.pop(dialogContext);

                          await _loadCurrentProfile();
                          await _loadRoomSeats();

                          if (!mounted) return;

                          showMessage(
                            'গিফট পাঠানো হয়েছে! '
                            'অবশিষ্ট কয়েন: '
                            '${result['sender_balance']}',
                          );
                        } catch (e) {
                          dialogSetState(() {
                            sending = false;
                          });

                          final message = e.toString();

                          showMessage(
                            message.contains('পর্যাপ্ত কয়েন')
                                ? 'আপনার পর্যাপ্ত কয়েন নেই।'
                                : 'গিফট পাঠানো যায়নি: $message',
                          );
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: brightGreen,
                  foregroundColor: Colors.white,
                ),
                child: Text(sending ? 'পাঠানো হচ্ছে...' : 'গিফট পাঠান'),
              ),
            ],
          );
        },
      );
    },
  );
}
