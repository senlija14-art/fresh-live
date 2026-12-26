import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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

class _GiftItem {
  final String name;
  final String emoji;
  final int coins;
  final String category;

  const _GiftItem(this.name, this.emoji, this.coins, this.category);
}

class _RoomGiftDialogState extends State<RoomGiftDialog> {
  static const Color bg = Color(0xFF11101F);
  static const Color panel = Color(0xFF1B1930);
  static const Color purple = Color(0xFF8B42D8);
  static const Color mint = Color(0xFF58E0C0);
  static const Color gold = Color(0xFFFFD84D);

  static const List<String> tabs = [
    'For you',
    'Lucky',
    'Super Lucky',
    'Flag',
    'CF',
  ];

  static const List<_GiftItem> gifts = [
    _GiftItem('Bell', '🔔', 20, 'Lucky'),
    _GiftItem('Socks', '🧦', 20, 'Lucky'),
    _GiftItem('Christmas Tree', '🎄', 20, 'Lucky'),
    _GiftItem('Christmas Gift', '🎁', 20, 'Lucky'),
    _GiftItem('Hot Air Balloon', '🎈', 20, 'Lucky'),
    _GiftItem('Sports Car', '🏎️', 20, 'Lucky'),
    _GiftItem('Santa Claus', '🎅', 20, 'Lucky'),
    _GiftItem('Snowman', '⛄', 20, 'Lucky'),
    _GiftItem('Rose', '🌹', 100, 'For you'),
    _GiftItem('Heart', '❤️', 500, 'For you'),
    _GiftItem('Flower', '💐', 1000, 'For you'),
    _GiftItem('Love', '💝', 2000, 'For you'),
    _GiftItem('Diamond', '💎', 5000, 'Super Lucky'),
    _GiftItem('Crown', '👑', 10000, 'Super Lucky'),
    _GiftItem('Car', '🚗', 20000, 'Super Lucky'),
    _GiftItem('Castle', '🏰', 50000, 'Super Lucky'),
    _GiftItem('Yacht', '🛥️', 100000, 'Super Lucky'),
    _GiftItem('Rocket', '🚀', 500000, 'Super Lucky'),
    _GiftItem('Royal Throne', '👑', 1000000, 'Super Lucky'),
    _GiftItem('Bangladesh Flag', '🇧🇩', 20, 'Flag'),
    _GiftItem('Pakistan Flag', '🇵🇰', 20, 'Flag'),
    _GiftItem('India Flag', '🇮🇳', 20, 'Flag'),
    _GiftItem('Philippines Flag', '🇵🇭', 20, 'Flag'),
    _GiftItem('Clover', '🍀', 20, 'CF'),
  ];

  String _activeTab = 'Lucky';
  int? _selectedIndex;
  int _quantity = 1;
  int _wallet = 0;
  int _sendingLevel = 0;
  bool _loadingWallet = true;
  bool _sending = false;

  List<_GiftItem> get _visibleGifts {
    if (_activeTab == 'For you') {
      return gifts.where((g) => g.category == 'For you' || g.category == 'Lucky').toList();
    }
    return gifts.where((g) => g.category == _activeTab).toList();
  }

  _GiftItem? get _selectedGift {
    final list = _visibleGifts;
    if (_selectedIndex == null || _selectedIndex! >= list.length) return null;
    return list[_selectedIndex!];
  }

  int get _totalCost => (_selectedGift?.coins ?? 0) * _quantity;

  @override
  void initState() {
    super.initState();
    _loadWallet();
  }

  Future<void> _loadWallet() async {
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) return;
      final row = await Supabase.instance.client
          .from('profiles')
          .select('coin_balance, sending_level')
          .eq('user_id', userId)
          .maybeSingle();
      if (!mounted) return;
      setState(() {
        _wallet = (row?['coin_balance'] as num?)?.toInt() ?? 0;
        _sendingLevel = (row?['sending_level'] as num?)?.toInt() ?? 0;
        _loadingWallet = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingWallet = false);
    }
  }

  String _coins(int value) {
    if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(value % 1000000 == 0 ? 0 : 1)}M';
    if (value >= 1000) return '${(value / 1000).toStringAsFixed(value % 1000 == 0 ? 0 : 1)}K';
    return '$value';
  }

  void _changeTab(String tab) {
    setState(() {
      _activeTab = tab;
      _selectedIndex = null;
    });
  }

  Future<void> _topUp() async {
    ScaffoldMessenger.of(widget.parentContext).showSnackBar(
      const SnackBar(
        content: Text('Coin Top Up / Payment screen এখনো যুক্ত করা হয়নি।'),
      ),
    );
  }

  Future<void> _sendGift() async {
    final gift = _selectedGift;
    if (gift == null || _sending) return;
    if (_quantity < 1 || _quantity > 999) return;

    setState(() => _sending = true);
    try {
      // Existing database RPC accepts one total coin amount, so quantity is
      // included in the total amount. Gift quantity is also written in name.
      await RoomDataService.instance.sendGift(
        receiverId: widget.receiverId,
        roomId: widget.roomId,
        giftName: _quantity == 1 ? gift.name : '${gift.name} x$_quantity',
        coinAmount: gift.coins * _quantity,
      );

      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(widget.parentContext).showSnackBar(
        SnackBar(
          content: Text('${gift.emoji} ${gift.name} x$_quantity পাঠানো হয়েছে'),
          backgroundColor: const Color(0xFF176B55),
        ),
      );
      await widget.onGiftSent?.call();
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('গিফট পাঠানো যায়নি: $e'),
          backgroundColor: Colors.red.shade800,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final visible = _visibleGifts;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.fromLTRB(0, 0, 0, 0),
      alignment: Alignment.bottomCenter,
      child: Container(
        height: screenHeight * 0.59,
        width: double.infinity,
        decoration: const BoxDecoration(
          color: panel,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Container(
              height: 5,
              width: 42,
              margin: const EdgeInsets.only(top: 9, bottom: 8),
              decoration: BoxDecoration(
                color: Colors.white30,
                borderRadius: BorderRadius.circular(9),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
              child: Row(
                children: [
                  const Text('🎁', style: TextStyle(fontSize: 22)),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'Gift  •  ${widget.receiverName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _sending ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white70),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 9),
              child: Row(
                children: [
                  Text('Lv.$_sendingLevel',
                      style: const TextStyle(color: gold, fontSize: 12)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: const LinearProgressIndicator(
                        value: 0.22,
                        minHeight: 7,
                        backgroundColor: Colors.white24,
                        valueColor: AlwaysStoppedAnimation<Color>(mint),
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Text('Lv.${1 + _sendingLevel}',
                      style: TextStyle(color: Colors.white54, fontSize: 12)),
                ],
              ),
            ),
            SizedBox(
              height: 46,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                children: [
                  for (final tab in tabs)
                    GestureDetector(
                      onTap: () => _changeTab(tab),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                        padding: const EdgeInsets.symmetric(horizontal: 15),
                        decoration: BoxDecoration(
                          color: _activeTab == tab ? purple : Colors.transparent,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: _activeTab == tab ? mint : Colors.white12,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          tab,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: _activeTab == tab ? FontWeight.bold : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 5),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(12, 7, 12, 8),
                itemCount: visible.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 7,
                  crossAxisSpacing: 7,
                  childAspectRatio: 0.76,
                ),
                itemBuilder: (context, index) {
                  final gift = visible[index];
                  final chosen = _selectedGift?.name == gift.name &&
                      _selectedGift?.category == gift.category;
                  return InkWell(
                    onTap: _sending ? null : () => setState(() => _selectedIndex = index),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      decoration: BoxDecoration(
                        color: chosen ? purple.withOpacity(0.48) : Colors.white.withOpacity(0.035),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: chosen ? mint : Colors.white10,
                          width: chosen ? 1.8 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Center(
                              child: Text(gift.emoji, style: const TextStyle(fontSize: 34)),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: Text(
                              gift.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.white, fontSize: 10.5),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 7),
                            child: Text(
                              '🪙 ${_coins(gift.coins)}',
                              style: const TextStyle(
                                color: gold,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Container(height: 1, color: Colors.white12),
            Padding(
              padding: const EdgeInsets.fromLTRB(13, 9, 13, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        const Text('🪙', style: TextStyle(fontSize: 22)),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            _loadingWallet ? '...' : _wallet.toString(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: gold,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 5),
                        OutlinedButton(
                          onPressed: _topUp,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: gold,
                            side: const BorderSide(color: gold),
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                            minimumSize: Size.zero,
                          ),
                          child: const Text('Top Up', style: TextStyle(fontSize: 10)),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: mint, width: 1.3),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: _sending || _quantity <= 1
                              ? null
                              : () => setState(() => _quantity--),
                          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.white),
                        ),
                        Text('x$_quantity',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: _sending || _quantity >= 999
                              ? null
                              : () => setState(() => _quantity++),
                          icon: const Icon(Icons.add, color: mint),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _selectedGift == null || _sending ? null : _sendGift,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: mint,
                      foregroundColor: const Color(0xFF092B28),
                      disabledBackgroundColor: Colors.white24,
                      padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                    ),
                    child: _sending
                        ? const SizedBox(
                            height: 17,
                            width: 17,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Send', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
            if (_selectedGift != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Text(
                  '${_selectedGift!.name} × $_quantity  •  মোট ${_totalCost.toString()} কয়েন',
                  style: const TextStyle(color: mint, fontSize: 11),
                ),
              ),
          ],
        ),
      ),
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
    barrierColor: Colors.black.withOpacity(0.68),
    barrierDismissible: true,
    builder: (dialogContext) => RoomGiftDialog(
      receiverId: receiverId,
      receiverName: receiverName,
      roomId: roomId,
      parentContext: context,
      onGiftSent: onGiftSent,
    ),
  );
}
