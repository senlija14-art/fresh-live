import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../services/room_data_service.dart';
import '../../services/zego_service.dart';
import '../../game/game_center_screen.dart';

/// Fresh Live room screen redesigned to follow the supplied purple-flower
/// seaside reference. ZegoService is intentionally used without changing it.
class RoomScreen extends StatefulWidget {
  final String roomName;
  final String roomID;
  final int seatCount;
  final VoidCallback? onMinimize;

  const RoomScreen({
    super.key,
    this.roomName = 'Fresh Live',
    this.roomID = '',
    this.seatCount = 20,
    this.onMinimize,
  });

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> with WidgetsBindingObserver {
  static const Color purple = Color(0xFF8E45D8);
  static const Color mint = Color(0xFFFFD66B);
  static const Color glass = Color(0xAA101B2B);


  int _roomSeatCount = 20;
  static const List<int> _availableSeatModes = [10, 12, 15, 20, 30];
  int get _seatTotal => _roomSeatCount;

  String get roomId {
    if (widget.roomID.trim().isNotEmpty) return widget.roomID.trim();
    final encoded = base64Url.encode(utf8.encode(widget.roomName)).replaceAll('=', '');
    return 'room_$encoded';
  }

  final _db = RoomDataService.instance;
  final _chatController = TextEditingController();
  final _chatScroll = ScrollController();

  bool _loading = true;
  bool _connected = false;
  bool _leaving = false;
  bool _muted = false;
  bool _roomMuted = false;
  bool _speakerOn = true;
  bool _isOwner = false;
  bool _isAdmin = false;
  bool _locked = false;
  bool _smoothMode = true;
  bool _blockEffects = false;
  bool _muteEmojiEffects = false;
  bool _soundEnabled = true;
  bool _showForYou = false;
  bool _isMinimized = false;
  bool _loadingForYou = false;
  List<Map<String, dynamic>> _forYouRooms = [];

  String _myName = 'Fresh Live User';
  String _myPhoto = '';
  String _myPublicId = '—';
  String _roomBackground = '';
  String _announcement = 'Welcome to the party';
  int _mySeat = -1;
  int _coins = 0;

  Map<int, Map<String, dynamic>> _seats = {};
  List<Map<String, dynamic>> _messages = [];
  final List<Map<String, dynamic>> _floatingReactions = [];
  final Set<String> _seenReactionIds = {};

  StreamSubscription<List<Map<String, dynamic>>>? _seatSub;
  StreamSubscription<List<Map<String, dynamic>>>? _messageSub;
  StreamSubscription<List<Map<String, dynamic>>>? _muteSub;
  RealtimeChannel? _giftChannel;
  final List<Map<String, dynamic>> _floatingGifts = [];
  final List<Map<String, dynamic>> _roomGiftFeed = [];
  int _roomGiftTotalCoins = 0;
  int _roomFeedTab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Keep the display awake for the entire time this room screen is open.
    unawaited(WakelockPlus.enable());
    _roomSeatCount = _availableSeatModes.contains(widget.seatCount)
        ? widget.seatCount
        : 20;
    _start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Re-enable after returning to Fresh Live if Android resumes the app.
    if (state == AppLifecycleState.resumed) {
      unawaited(WakelockPlus.enable());
    }
  }

  Future<void> _start() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) throw Exception('প্রথমে লগইন করুন।');

      final profile = await _db.ensureProfile();
      _myName = (profile['display_name'] ?? 'Fresh Live User').toString();
      _myPhoto = (profile['photo_url'] ?? '').toString();
      _coins = int.tryParse('${profile['coin_balance'] ?? 0}') ?? 0;

      final idRow = await Supabase.instance.client
          .from('user_public_ids')
          .select('public_id')
          .eq('user_id', user.id)
          .maybeSingle();
      _myPublicId = idRow?['public_id']?.toString() ?? '—';

      _isOwner = await _db.isRoomOwner(roomId);
      _isAdmin = _isOwner || await _db.isRoomAdmin(roomId);

      final room = await _db.getLiveRoom(roomId);
      _roomBackground = room?['room_image_url']?.toString() ?? '';

      final settings = await _db.getRoomSettings(roomId);
      if (settings != null) {
        _announcement = (settings['announcement'] ?? _announcement).toString();
        _locked = settings['is_locked'] == true;
        final savedMode = (settings['room_mode'] ?? '').toString().toLowerCase();
        if (savedMode.startsWith('seats_')) {
          final savedCount = int.tryParse(savedMode.substring(6));
          if (savedCount != null && _availableSeatModes.contains(savedCount)) {
            _roomSeatCount = savedCount;
          }
        }
      }

      // When returning from the minimized room, keep the existing
      // ZEGOCLOUD session instead of joining the same room a second time.
      if (!ZegoService.instance.isJoined) {
        await ZegoService.instance.joinRoom(
          roomID: roomId,
          userID: user.id,
          userName: _myName,
        );
      }

      await Supabase.instance.client.rpc(
        'join_live_room',
        params: {'p_room_id': roomId},
      );

      await _loadSeats();
      _listenSeats();
      _listenMessages();
      _listenMutes();
      _listenRoomGifts();

      if (mounted) setState(() {
        _connected = true;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        _toast('রুমে সংযোগ হয়নি: $e');
      }
    }
  }

  Future<void> _loadSeats() async {
    try {
      final rows = await _db.getRoomSeats(roomId);
      await _applySeats(rows);
    } catch (e) {
      debugPrint('Room seats: $e');
    }
  }

  void _listenSeats() {
    _seatSub = _db.watchRoomSeats(roomId).listen((rows) {
      _applySeats(rows);
    }, onError: (e) => debugPrint('Seat stream: $e'));
  }

  Future<void> _applySeats(List<Map<String, dynamic>> rows) async {
    final ids = rows.map((e) => e['user_id'].toString()).toSet().toList();
    final profiles = await _db.getProfiles(ids);
    final mapped = <int, Map<String, dynamic>>{};
    for (final row in rows) {
      final number = int.tryParse('${row['seat_number']}');
      final id = row['user_id'].toString();
      if (number != null) {
        mapped[number] = {...?profiles[id], 'user_id': id};
      }
    }
    if (!mounted) return;
    final mine = _db.currentUserId;
    setState(() {
      _seats = mapped;
      final entry = mapped.entries.where((e) => e.value['user_id'] == mine);
      _mySeat = entry.isEmpty ? -1 : entry.first.key;
    });
  }

  void _listenMessages() {
    _messageSub = _db.watchRoomMessages(roomId).listen((rows) {
      if (!mounted) return;
      final normalMessages = <Map<String, dynamic>>[];
      for (final row in rows) {
        final message = (row['message'] ?? '').toString();
        if (message.startsWith('::reaction::')) {
          final reactionId = (row['id'] ?? '').toString();
          if (reactionId.isNotEmpty && _seenReactionIds.add(reactionId)) {
            final payload = message.substring('::reaction::'.length);
            final parts = payload.split('::');
            final seat = parts.length >= 2 ? int.tryParse(parts[0]) : null;
            final emoji = parts.length >= 2 ? parts.sublist(1).join('::') : payload;
            final senderId = (row['user_id'] ?? '').toString();
            int? senderSeat;
            for (final entry in _seats.entries) {
              if (entry.value['user_id']?.toString() == senderId) {
                senderSeat = entry.key;
                break;
              }
            }
            final targetSeat = seat ?? senderSeat;
            if (targetSeat != null && emoji.isNotEmpty) {
              _showFloatingReaction(reactionId, emoji, targetSeat);
            }
          }
        } else {
          normalMessages.add(row);
        }
      }
      setState(() => _messages = normalMessages);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_chatScroll.hasClients) {
          _chatScroll.animateTo(
            _chatScroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          );
        }
      });
    }, onError: (e) => debugPrint('Room chat: $e'));
  }

  void _listenMutes() {
    _muteSub = _db.watchRoomMutes(roomId).listen((rows) async {
      final id = _db.currentUserId;
      final muted = id != null && rows.any((r) => r['user_id']?.toString() == id);
      try {
        await ZegoService.instance.setRoomForcedMuted(muted);
        if (_mySeat > 0 && ZegoService.instance.isPublishing) {
          await ZegoService.instance.setMicrophoneMuted(_muted || muted);
        }
      } catch (e) {
        debugPrint('Zego forced mute: $e');
      }
      if (mounted) setState(() => _roomMuted = muted);
    }, onError: (e) => debugPrint('Mute stream: $e'));
  }

  void _listenRoomGifts() {
    _giftChannel = Supabase.instance.client
        .channel('room-gifts-$roomId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'gift_transactions',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'room_id',
            value: roomId,
          ),
          callback: (payload) {
            final row = payload.newRecord;
            final giftName = (row['gift_name'] ?? 'Gift').toString();
            final cleanName = giftName.replaceFirst(RegExp(r'\s+x\d+$'), '');
            const emojiByGift = <String, String>{
              'Love Heart': '💗', 'Couple Ring': '💍', 'Love Bear': '🧸',
              'Cupid': '💘', 'Rose': '🌹', 'Heart': '💖', 'Flower': '💐',
              'Love': '💝', 'Cake': '🎂', 'Diamond': '💎',
              'Lucky Clover': '🍀', 'Lucky Bag': '🧧', 'Golden Star': '🌟',
              'Treasure': '🏆', 'Sports Car': '🏎️', 'Yacht': '🛥️',
              'Castle': '🏰', 'Galaxy': '🌌',
            };
            final emoji = emojiByGift[cleanName] ?? '🎁';
            final id = (row['id'] ?? '${DateTime.now().microsecondsSinceEpoch}').toString();
            if (!mounted || _blockEffects) return;
            final senderName = (row['sender_name'] ??
                    row['sender_display_name'] ??
                    row['from_name'] ??
                    row['display_name'] ??
                    'A member').toString();
            final receiverName = (row['receiver_name'] ??
                    row['to_name'] ??
                    row['recipient_name'] ??
                    'room member').toString();
            final coinValue = int.tryParse(
                  '${row['coin_amount'] ?? row['total_coins'] ?? row['amount'] ?? row['price'] ?? 0}',
                ) ??
                0;
            final winValue = int.tryParse(
                  '${row['win_amount'] ?? row['won_coins'] ?? row['winning_coins'] ?? 0}',
                ) ??
                0;
            final multiplier = row['multiplier'] ?? row['win_multiplier'];
            setState(() {
              _floatingGifts.add({
                'id': id,
                'emoji': emoji,
                'name': cleanName,
              });
              _roomGiftFeed.insert(0, {
                'id': id,
                'sender': senderName,
                'receiver': receiverName,
                'gift': cleanName,
                'coins': coinValue,
                'win': winValue,
                'multiplier': multiplier,
                'created_at': row['created_at'],
              });
              if (_roomGiftFeed.length > 12) {
                _roomGiftFeed.removeLast();
              }
              _roomGiftTotalCoins += coinValue;
            });
            Timer(const Duration(milliseconds: 3200), () {
              if (!mounted) return;
              setState(() {
                _floatingGifts.removeWhere((item) => item['id'] == id);
              });
            });
          },
        )
        .subscribe();
  }

  Future<void> _takeSeat(int number) async {
    if (_leaving) return;
    final occupied = _seats[number];
    if (occupied != null) {
      _showMember(occupied);
      return;
    }

    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 16, 18, 8),
              child: Text('মাইক সিট', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            ListTile(
              leading: const Icon(Icons.mic, color: Colors.green),
              title: const Text('Take the mic'),
              onTap: () => Navigator.pop(ctx, 'take'),
            ),
            if (_isAdmin)
              ListTile(
                leading: const Icon(Icons.lock_outline, color: Colors.deepOrange),
                title: const Text('Lock the mic / Unlock room'),
                onTap: () => Navigator.pop(ctx, 'lock'),
              ),
            ListTile(
              leading: const Icon(Icons.person_add_alt_1, color: Colors.blue),
              title: const Text('Invite your friends'),
              onTap: () => Navigator.pop(ctx, 'invite'),
            ),
            ListTile(
              leading: const Icon(Icons.close, color: Colors.grey),
              title: const Text('Cancel'),
              onTap: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    );

    if (!mounted || action == null) return;
    if (action == 'take') {
      await _takeSeatNow(number);
    } else if (action == 'lock') {
      try {
        final next = !_locked;
        await _db.updateRoomSettings(roomId: roomId, isLocked: next);
        if (mounted) setState(() => _locked = next);
        _toast(next ? 'রুম লক করা হয়েছে।' : 'রুম আনলক করা হয়েছে।');
      } catch (e) {
        _toast('লক পরিবর্তন হয়নি: $e');
      }
    } else if (action == 'invite') {
      await _showInviteDialog();
    }
  }

  Future<void> _showInviteDialog() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Invite your friends'),
        content: SelectableText('Fresh Live room: $roomId'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  Future<void> _takeSeatNow(int number) async {
    final permission = await Permission.microphone.request();
    try {
      if (_mySeat > 0) {
        await ZegoService.instance.stopTalking();
        await _db.leaveSeat(roomId);
      }
      await _db.takeSeat(roomId: roomId, seatNumber: number);
      await _loadSeats();
      if (!permission.isGranted) {
        _toast('সিট নিয়েছেন। কথা বলতে Microphone permission দিন।');
        return;
      }
      if (!ZegoService.instance.isJoined) {
        _toast('সিট নিয়েছেন, কিন্তু Zego সংযোগ পাওয়া যায়নি।');
        return;
      }
      await ZegoService.instance.startTalking();
      await ZegoService.instance.setMicrophoneMuted(_muted || _roomMuted);
    } catch (e) {
      _toast('সিট নেওয়া যায়নি: $e');
    }
  }

  Future<void> _leaveSeat() async {
    try {
      await ZegoService.instance.stopTalking();
      await _db.leaveSeat(roomId);
      if (mounted) setState(() {
        _mySeat = -1;
        _muted = false;
      });
      await _loadSeats();
    } catch (e) {
      _toast('সিট ছাড়া যায়নি: $e');
    }
  }

  Future<void> _toggleMic() async {
    if (_roomMuted) {
      _toast('Room Admin আপনার মাইক বন্ধ রেখেছেন।');
      return;
    }
    if (_mySeat < 1) {
      _toast('আগে একটি মাইক সিটে বসুন।');
      return;
    }
    try {
      if (!ZegoService.instance.isPublishing) {
        final permission = await Permission.microphone.request();
        if (!permission.isGranted) {
          _toast('Microphone permission প্রয়োজন।');
          return;
        }
        if (!ZegoService.instance.isJoined) {
          _toast('Zego Voice সংযোগ পাওয়া যাচ্ছে না।');
          return;
        }
        await ZegoService.instance.startTalking();
        await ZegoService.instance.setMicrophoneMuted(false);
        if (mounted) setState(() => _muted = false);
        return;
      }

      final next = !_muted;
      await ZegoService.instance.setMicrophoneMuted(next);
      if (mounted) setState(() => _muted = next);
    } catch (e) {
      _toast('মাইক পরিবর্তন হয়নি: $e');
    }
  }

  Future<void> _toggleSpeaker() async {
    try {
      final next = !_speakerOn;
      await ZegoService.instance.setSpeakerOn(next);
      if (mounted) setState(() => _speakerOn = next);
    } catch (e) {
      _toast('Speaker পরিবর্তন হয়নি: $e');
    }
  }

  Future<void> _sendChat() async {
    final message = _chatController.text.trim();
    if (message.isEmpty) return;
    try {
      await _db.sendRoomMessage(
        roomId: roomId,
        message: message,
        displayName: _myName,
      );
      _chatController.clear();
    } catch (e) {
      _toast('মেসেজ পাঠানো যায়নি: $e');
    }
  }

  void _openChat() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF24152D),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 16, right: 16, top: 18,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 18,
        ),
        child: Row(children: [
          Expanded(child: TextField(
            controller: _chatController,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'Write a message...',
              hintStyle: TextStyle(color: Colors.white54),
              border: OutlineInputBorder(),
            ),
            onSubmitted: (_) => _sendChat(),
          )),
          IconButton(
            onPressed: () { _sendChat(); Navigator.pop(ctx); },
            icon: const Icon(Icons.send, color: mint),
          ),
        ]),
      ),
    );
  }

  void _openEmojiPicker() {
    const emojis = ['😀', '😁', '😂', '🥰', '😍', '😘', '😊', '😉', '😎', '😭', '😡', '👏', '👍', '❤️', '💖', '🔥', '🎉', '🌹', '🙏', '👋'];
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF24152D),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: emojis.map((emoji) => InkWell(
              onTap: () {
                Navigator.pop(ctx);
                _sendFloatingEmoji(emoji);
              },
              child: SizedBox(
                width: 42,
                height: 42,
                child: Center(child: Text(emoji, style: const TextStyle(fontSize: 25))),
              ),
            )).toList(),
          ),
        ),
      ),
    );
  }

  Future<void> _sendFloatingEmoji(String emoji) async {
    if (_mySeat < 1 || !_seats.containsKey(_mySeat)) {
      _toast('ইমোজি পাঠানোর আগে একটি মাইক সিটে বসুন।');
      return;
    }
    try {
      // The seat number is stored with the reaction in room_messages.
      // Supabase Realtime delivers the same event to every room member.
      await _db.sendRoomReaction(
        roomId: roomId,
        seatNumber: _mySeat,
        emoji: emoji,
        displayName: _myName,
      );
    } catch (e) {
      _toast('ইমোজি পাঠানো যায়নি: $e');
    }
  }

  void _showFloatingReaction(String id, String emoji, int seatNumber) {
    if (!mounted || _muteEmojiEffects || _blockEffects) return;
    setState(() {
      _floatingReactions.add({
        'id': id,
        'emoji': emoji,
        'seat': seatNumber,
        'created': DateTime.now().millisecondsSinceEpoch,
      });
    });
    Timer(const Duration(milliseconds: 2300), () {
      if (!mounted) return;
      setState(() {
        _floatingReactions.removeWhere((item) => item['id'] == id);
      });
    });
  }

  Future<void> _sendGift({String? receiverId}) async {
    final currentUserId = _db.currentUserId;
    if (currentUserId == null) {
      _toast('প্রথমে লগইন করুন।');
      return;
    }

    final recipients = _seats.entries
        .where((entry) => entry.value['user_id']?.toString() != currentUserId)
        .map((entry) => <String, dynamic>{
              'user_id': entry.value['user_id'].toString(),
              'display_name': (entry.value['display_name'] ?? 'Fresh Live User').toString(),
              'photo_url': (entry.value['photo_url'] ?? '').toString(),
              'seat_number': entry.key,
            })
        .toList()
      ..sort((a, b) => (a['seat_number'] as int).compareTo(b['seat_number'] as int));

    String? selectedReceiver = receiverId;
    if (selectedReceiver == null && recipients.length == 1) {
      selectedReceiver = recipients.first['user_id'].toString();
    }

    const gifts = <String, List<Map<String, dynamic>>>{
      'CP': [
        {'name': 'Love Heart', 'emoji': '💗', 'price': 99},
        {'name': 'Couple Ring', 'emoji': '💍', 'price': 520},
        {'name': 'Love Bear', 'emoji': '🧸', 'price': 999},
        {'name': 'Cupid', 'emoji': '💘', 'price': 1999},
      ],
      'Gift': [
        {'name': 'Rose', 'emoji': '🌹', 'price': 100},
        {'name': 'Heart', 'emoji': '💖', 'price': 500},
        {'name': 'Flower', 'emoji': '💐', 'price': 1000},
        {'name': 'Love', 'emoji': '💝', 'price': 2000},
        {'name': 'Cake', 'emoji': '🎂', 'price': 3000},
        {'name': 'Diamond', 'emoji': '💎', 'price': 5000},
      ],
      'Lucky': [
        {'name': 'Lucky Clover', 'emoji': '🍀', 'price': 88},
        {'name': 'Lucky Bag', 'emoji': '🧧', 'price': 888},
        {'name': 'Golden Star', 'emoji': '🌟', 'price': 1888},
        {'name': 'Treasure', 'emoji': '🏆', 'price': 8888},
      ],
      'Exclusive': [
        {'name': 'Sports Car', 'emoji': '🏎️', 'price': 9999},
        {'name': 'Yacht', 'emoji': '🛥️', 'price': 19999},
        {'name': 'Castle', 'emoji': '🏰', 'price': 29999},
        {'name': 'Galaxy', 'emoji': '🌌', 'price': 49999},
      ],
    };

    String category = 'Gift';
    Map<String, dynamic>? selectedGift = gifts[category]!.first;
    int quantity = 1;
    bool sending = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF21152B),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final giftItems = gifts[category]!;
          final total = (selectedGift?['price'] as int? ?? 0) * quantity;
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                left: 14,
                right: 14,
                top: 12,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 12,
              ),
              child: SizedBox(
                height: MediaQuery.of(ctx).size.height * .70,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white30,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Gift Box',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const Icon(Icons.monetization_on, color: Colors.amber, size: 19),
                        const SizedBox(width: 5),
                        Text(
                          '$_coins',
                          style: const TextStyle(
                            color: Colors.amber,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (receiverId == null)
                      DropdownButtonFormField<String>(
                        value: recipients.any((r) => r['user_id'] == selectedReceiver)
                            ? selectedReceiver
                            : null,
                        dropdownColor: const Color(0xFF382544),
                        decoration: InputDecoration(
                          labelText: 'গিফট কাকে পাঠাবেন?',
                          labelStyle: const TextStyle(color: Colors.white70),
                          prefixIcon: const Icon(Icons.person, color: mint),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Colors.white24),
                          ),
                        ),
                        style: const TextStyle(color: Colors.white),
                        items: recipients.map((recipient) {
                          return DropdownMenuItem<String>(
                            value: recipient['user_id'].toString(),
                            child: Text(
                              '${recipient['display_name']}  •  Seat ${recipient['seat_number']}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        }).toList(),
                        onChanged: sending
                            ? null
                            : (value) => setSheetState(() => selectedReceiver = value),
                      )
                    else
                      Text(
                        'Recipient: ${_seats.values.firstWhere(
                          (item) => item['user_id']?.toString() == receiverId,
                          orElse: () => <String, dynamic>{'display_name': 'Selected user'},
                        )['display_name']}',
                        style: const TextStyle(color: mint),
                      ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: gifts.keys.map((name) {
                          final active = category == name;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(name),
                              selected: active,
                              selectedColor: purple,
                              backgroundColor: const Color(0xFF382544),
                              labelStyle: TextStyle(
                                color: active ? Colors.white : Colors.white70,
                                fontWeight: FontWeight.w600,
                              ),
                              onSelected: sending
                                  ? null
                                  : (_) => setSheetState(() {
                                        category = name;
                                        selectedGift = gifts[name]!.first;
                                      }),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: GridView.builder(
                        itemCount: giftItems.length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 9,
                          crossAxisSpacing: 9,
                          childAspectRatio: .95,
                        ),
                        itemBuilder: (context, index) {
                          final item = giftItems[index];
                          final active = selectedGift?['name'] == item['name'];
                          return InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: sending
                                ? null
                                : () => setSheetState(() => selectedGift = item),
                            child: Container(
                              decoration: BoxDecoration(
                                color: active
                                    ? purple.withOpacity(.28)
                                    : Colors.white.withOpacity(.055),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: active ? mint : Colors.white12,
                                  width: active ? 1.6 : 1,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(item['emoji'].toString(),
                                      style: const TextStyle(fontSize: 35)),
                                  const SizedBox(height: 5),
                                  Text(
                                    item['name'].toString(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '🪙 ${item['price']}',
                                    style: const TextStyle(
                                      color: Colors.amber,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Text('Quantity', style: TextStyle(color: Colors.white70)),
                        const SizedBox(width: 8),
                        for (final amount in [1, 10, 99])
                          Padding(
                            padding: const EdgeInsets.only(right: 7),
                            child: ChoiceChip(
                              label: Text('${amount}x'),
                              selected: quantity == amount,
                              selectedColor: purple,
                              backgroundColor: const Color(0xFF382544),
                              labelStyle: TextStyle(
                                color: quantity == amount ? Colors.white : Colors.white70,
                                fontWeight: FontWeight.bold,
                              ),
                              onSelected: sending
                                  ? null
                                  : (_) => setSheetState(() => quantity = amount),
                            ),
                          ),
                        const Spacer(),
                        Flexible(
                          child: Text(
                            'Total: $total coins',
                            textAlign: TextAlign.end,
                            style: const TextStyle(
                              color: Colors.amber,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(
                      height: 46,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFB85AE8),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: sending ||
                                selectedGift == null ||
                                selectedReceiver == null ||
                                total <= 0
                            ? null
                            : () async {
                                if (total > _coins) {
                                  _toast('পর্যাপ্ত কয়েন নেই।');
                                  return;
                                }
                                setSheetState(() => sending = true);
                                try {
                                  final giftName = selectedGift!['name'].toString();
                                  final giftResult = await _db.sendGift(
                                    receiverId: selectedReceiver!,
                                    roomId: roomId,
                                    giftName: quantity == 1
                                        ? giftName
                                        : '$giftName x$quantity',
                                    coinAmount: total,
                                  );
                                  final balanceRow = await Supabase.instance.client
                                      .from('profiles')
                                      .select('coin_balance')
                                      .eq('user_id', currentUserId)
                                      .maybeSingle();
                                  final refreshedCoins = int.tryParse(
                                    '${balanceRow?['coin_balance'] ?? (_coins - total)}',
                                  ) ?? (_coins - total);
                                  if (!mounted) return;
                                  setState(() => _coins = refreshedCoins);
                                  if (ctx.mounted) Navigator.pop(ctx);
                                  final commission = int.tryParse('${giftResult['app_commission'] ?? 0}') ?? 0;
                                  final receiverAmount = int.tryParse('${giftResult['receiver_amount'] ?? 0}') ?? 0;
                                  _toast('$giftName পাঠানো হয়েছে। অ্যাপ কমিশন: $commission, প্রাপক পেয়েছেন: $receiverAmount কয়েন।');
                                } catch (e) {
                                  setSheetState(() => sending = false);
                                  _toast('Gift পাঠানো যায়নি: $e');
                                }
                              },
                        icon: sending
                            ? const SizedBox(
                                width: 17,
                                height: 17,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.card_giftcard),
                        label: Text(sending ? 'Sending...' : 'SEND GIFT'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _memberTag(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(.16),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(.7)),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }

  void _showMember(Map<String, dynamic> member) {
    final name = (member['display_name'] ?? 'Fresh Live User').toString();
    final photo = (member['photo_url'] ?? '').toString();
    final id = (member['public_id'] ?? '—').toString();
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF24152D),
      builder: (ctx) => SafeArea(child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          CircleAvatar(radius: 38, backgroundImage: photo.isEmpty ? null : NetworkImage(photo),
            child: photo.isEmpty ? const Icon(Icons.person, size: 35) : null),
          const SizedBox(height: 10),
          Text(name, style: const TextStyle(color: Colors.white, fontSize: 18)),
          Text('ID: $id', style: const TextStyle(color: Colors.white60)),
          const SizedBox(height: 7),
          Wrap(
            spacing: 7,
            children: [
              _memberTag('VIP', Colors.amber),
              _memberTag('LV ${member['sending_level'] ?? member['level'] ?? 1}', Colors.deepPurpleAccent),
              if ((member['selected_frame'] ?? '').toString().isNotEmpty)
                _memberTag('Frame', Colors.pinkAccent),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(spacing: 7, runSpacing: 6, children: [
            OutlinedButton.icon(
              onPressed: () async {
                try {
                  await _db.sendRoomHi(roomId: roomId, displayName: _myName);
                  if (ctx.mounted) Navigator.pop(ctx);
                  _toast('Hi পাঠানো হয়েছে।');
                } catch (e) { _toast('Hi পাঠানো যায়নি: $e'); }
              },
              icon: const Icon(Icons.waving_hand, size: 16), label: const Text('Hi'),
            ),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                _toast('@$name');
              },
              icon: const Icon(Icons.alternate_email, size: 16), label: const Text('Mention'),
            ),
            OutlinedButton.icon(
              onPressed: () { Navigator.pop(ctx); _sendGift(receiverId: member['user_id']?.toString()); },
              icon: const Icon(Icons.card_giftcard, size: 16), label: const Text('Gift'),
            ),
            OutlinedButton.icon(
              onPressed: () async {
                try {
                  await _db.followUser(member['user_id'].toString());
                  if (ctx.mounted) Navigator.pop(ctx);
                  _toast('Follow করা হয়েছে।');
                } catch (e) { _toast('Follow হয়নি: $e'); }
              },
              icon: const Icon(Icons.person_add_alt_1, size: 16), label: const Text('Follow'),
            ),
            if (_isAdmin && member['user_id']?.toString() != _db.currentUserId) ...[
              OutlinedButton.icon(
                onPressed: () async {
                  try {
                    await _db.setRoomMute(roomId: roomId, userId: member['user_id'].toString(), muted: true);
                    if (ctx.mounted) Navigator.pop(ctx);
                  } catch (e) { _toast('$e'); }
                },
                icon: const Icon(Icons.mic_off, size: 16), label: const Text('Mute'),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  try {
                    await _db.kickRoomMember(roomId: roomId, userId: member['user_id'].toString());
                    if (ctx.mounted) Navigator.pop(ctx);
                    await _loadSeats();
                  } catch (e) { _toast('Kick হয়নি: $e'); }
                },
                icon: const Icon(Icons.logout, size: 16), label: const Text('Kick'),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  try {
                    await _db.blockRoomMember(roomId: roomId, userId: member['user_id'].toString());
                    if (ctx.mounted) Navigator.pop(ctx);
                    await _loadSeats();
                  } catch (e) { _toast('Block হয়নি: $e'); }
                },
                icon: const Icon(Icons.block, size: 16), label: const Text('Block'),
              ),
              if (_isOwner)
                OutlinedButton.icon(
                  onPressed: () async {
                    try {
                      await _db.setRoomAdmin(roomId: roomId, userId: member['user_id'].toString(), makeAdmin: true);
                      if (ctx.mounted) Navigator.pop(ctx);
                      _toast('Admin করা হয়েছে।');
                    } catch (e) { _toast('Admin করা যায়নি: $e'); }
                  },
                  icon: const Icon(Icons.admin_panel_settings, size: 16), label: const Text('Make Admin'),
                ),
            ],
          ]),
        ]),
      )),
    );
  }

  Future<void> _openMusic() async {
    final title = TextEditingController();
    final artist = TextEditingController();
    final url = TextEditingController();
    final add = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF24152D),
        title: const Text('Add room music', style: TextStyle(color: Colors.white)),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: title, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Song title')),
          TextField(controller: artist, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Artist')),
          TextField(controller: url, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Audio URL')),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Close')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Add')),
        ],
      ),
    );
    if (add == true) {
      try {
        await _db.addRoomMusic(
          roomId: roomId,
          title: title.text.trim(),
          artist: artist.text.trim(),
          audioUrl: url.text.trim(),
        );
        _toast('Music queue-তে যোগ হয়েছে।');
      } catch (e) { _toast('Music যোগ হয়নি: $e'); }
    }
    title.dispose();
    artist.dispose();
    url.dispose();
    try {
      final queue = await _db.getRoomMusicQueue(roomId);
      if (!mounted) return;
      showModalBottomSheet(
        context: context,
        backgroundColor: const Color(0xFF24152D),
        builder: (ctx) => SafeArea(child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(title: Text('Room Music Queue', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            if (queue.isEmpty)
              const ListTile(title: Text('Queue is empty', style: TextStyle(color: Colors.white70))),
            ...queue.map((track) => ListTile(
              leading: const Icon(Icons.music_note, color: mint),
              title: Text('${track['title'] ?? 'Untitled'}', style: const TextStyle(color: Colors.white)),
              subtitle: Text('${track['artist'] ?? ''}', style: const TextStyle(color: Colors.white60)),
            )),
          ],
        )),
      );
    } catch (e) { _toast('Music queue পাওয়া যায়নি: $e'); }
  }

  void _openMore() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.black.withOpacity(.94),
      barrierColor: Colors.black54,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: StatefulBuilder(
          builder: (ctx, refresh) => SizedBox(
            height: MediaQuery.of(ctx).size.height * .82,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Tools',
                    style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 18),
                  GridView.count(
                    crossAxisCount: 5,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 20,
                    crossAxisSpacing: 6,
                    childAspectRatio: .72,
                    children: [
                      _roomToolItem(Icons.dashboard_customize, 'Room Mode', () { Navigator.pop(ctx); _chooseRoomMode(); }),
                      _roomToolItem(Icons.card_giftcard, 'Red Packet', () { Navigator.pop(ctx); _openRedPacket(); }),
                      _roomToolItem(Icons.sports_kabaddi, 'PK', () { Navigator.pop(ctx); _createPk(); }),
                      _roomToolItem(Icons.cleaning_services, 'Clean Chat', () { Navigator.pop(ctx); _showPublicScreen(); }),
                      _roomToolItem(Icons.chair_alt, 'Seat', () { Navigator.pop(ctx); _openSeatTools(); }),
                      _roomToolItem(Icons.checkroom, 'Room Theme', () { Navigator.pop(ctx); _chooseRoomDecor(); }),
                      _roomToolItem(Icons.graphic_eq, 'Music', () { Navigator.pop(ctx); _openMusic(); }),
                      _roomToolItem(Icons.auto_awesome, 'Effects', () { Navigator.pop(ctx); _openGames(); }),
                      _roomToolItem(Icons.share, 'Share', () { Navigator.pop(ctx); _showInviteDialog(); }),
                      _roomToolItem(_locked ? Icons.lock_open : Icons.lock, _locked ? 'Unlock' : 'Lock', () { Navigator.pop(ctx); _toggleLock(); }),
                      _roomToolItem(Icons.emoji_events, 'Ranking', () { Navigator.pop(ctx); _openRanking(); }),
                      _roomToolItem(Icons.videogame_asset, 'Games', () { Navigator.pop(ctx); _openGames(); }),
                      _roomToolItem(Icons.settings, 'Settings', () { Navigator.pop(ctx); _openRoomSettings(); }),
                      _roomToolItem(Icons.report, 'Report', () { Navigator.pop(ctx); _showRoomReport(); }),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Text('Entertainment',
                    style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 16),
                  GridView.count(
                    crossAxisCount: 4,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 18,
                    crossAxisSpacing: 8,
                    childAspectRatio: .82,
                    children: [
                      _roomToolItem(Icons.casino, 'Lucky Number', () { Navigator.pop(ctx); _showLuckyNumber(); }),
                      _roomToolItem(Icons.flag, 'Launch Event', () { Navigator.pop(ctx); _launchRoomEvent(); }),
                      _roomToolItem(Icons.card_giftcard, 'Treasure', () { Navigator.pop(ctx); _openTreasure(); }),
                      _roomToolItem(Icons.group, 'Members', () { Navigator.pop(ctx); _openAdminPanel(); }),
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Text('Quick Settings',
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 16),
                  Row(children: [
                    _toolItem(Icons.flash_off, 'Smooth Mode', _smoothMode, () {
                      setState(() => _smoothMode = !_smoothMode);
                      refresh(() {});
                    }),
                    _toolItem(Icons.auto_awesome_motion, 'Block effects', _blockEffects, () {
                      setState(() => _blockEffects = !_blockEffects);
                      refresh(() {});
                    }),
                    _toolItem(_soundEnabled ? Icons.volume_up : Icons.volume_off, 'Sound', _soundEnabled, () async {
                      setState(() => _soundEnabled = !_soundEnabled);
                      await ZegoService.instance.setSpeakerOn(_soundEnabled);
                      if (mounted) setState(() => _speakerOn = _soundEnabled);
                      refresh(() {});
                    }),
                    _toolItem(Icons.emoji_emotions, 'Mute emojis', _muteEmojiEffects, () {
                      setState(() => _muteEmojiEffects = !_muteEmojiEffects);
                      refresh(() {});
                    }),
                  ]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }


  Widget _toolItem(IconData icon, String label, bool active, VoidCallback onTap) {
    return Expanded(child: InkWell(
      onTap: onTap,
      child: Column(children: [
        Container(
          width: 66, height: 66,
          decoration: BoxDecoration(
            color: active ? const Color(0xFF303035) : const Color(0xFF1B1B1F),
            shape: BoxShape.circle,
            border: Border.all(color: active ? const Color(0xFF777777) : Colors.white10),
          ),
          child: Icon(icon, color: Colors.white, size: 30),
        ),
        const SizedBox(height: 8),
        Text(label, textAlign: TextAlign.center, maxLines: 2,
          style: const TextStyle(color: Colors.white70, fontSize: 11)),
      ]),
    ));
  }

  Widget _roomToolItem(IconData icon, String label, VoidCallback onTap) {
    return SizedBox(
      width: (MediaQuery.of(context).size.width - 54) / 5,
      child: InkWell(
        onTap: onTap,
        child: Column(children: [
          Container(
            width: 58, height: 58,
            decoration: const BoxDecoration(color: Color(0xFF202024), shape: BoxShape.circle),
            child: Icon(icon, color: Colors.white, size: 29),
          ),
          const SizedBox(height: 8),
          Text(label, textAlign: TextAlign.center, maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, fontSize: 10.5)),
        ]),
      ),
    );
  }

  Future<void> _chooseRoomMode() async {
    if (!_isAdmin) {
      _toast('শুধু Owner/Admin Room Mode পরিবর্তন করতে পারবেন।');
      return;
    }

    String selectedTheme = 'default';
    final selected = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => Dialog(
          backgroundColor: const Color(0xFF1D2030),
          insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * .82,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 12, 8),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text('Room Mode',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w600)),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
                    children: [
                      const Text('Room Mode',
                        style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 118,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            _roomModeThemeCard('game', 'Game', Icons.sports_esports, selectedTheme, (v) => refresh(() => selectedTheme = v)),
                            _roomModeThemeCard('default', 'Default', Icons.mic, selectedTheme, (v) => refresh(() => selectedTheme = v)),
                            _roomModeThemeCard('birthday', 'Birthday Theme', Icons.cake, selectedTheme, (v) => refresh(() => selectedTheme = v)),
                            _roomModeThemeCard('cp', 'CP Theme', Icons.favorite, selectedTheme, (v) => refresh(() => selectedTheme = v)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      const Text('Seats',
                        style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 12),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.18,
                        children: [
                          for (final count in _availableSeatModes)
                            _roomModeSeatCard(count, _roomSeatCount, () => Navigator.pop(ctx, count)),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 10, 24, 20),
                  child: SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFFE8F04C), Color(0xFF28C9D9)]),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: TextButton(
                        onPressed: () => Navigator.pop(ctx, _roomSeatCount),
                        child: const Text('Apply',
                          style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (selected == null) return;
    final occupiedBeyondSelection = _seats.keys.any((seat) => seat > selected);
    if (occupiedBeyondSelection) {
      _toast('আগে $selected নম্বরের বেশি সিটগুলো খালি করতে হবে।');
      return;
    }

    try {
      await _db.updateRoomSettings(
        roomId: roomId,
        roomMode: 'seats_$selected',
      );
      if (!mounted) return;
      setState(() => _roomSeatCount = selected);
      _toast('Room Mode সংরক্ষণ হয়েছে।');
    } catch (e) {
      _toast('Room Mode সংরক্ষণ হয়নি: $e');
    }
  }

  Widget _roomModeThemeCard(
    String value,
    String label,
    IconData icon,
    String selected,
    ValueChanged<String> onSelect,
  ) {
    final active = value == selected;
    return GestureDetector(
      onTap: () => onSelect(value),
      child: Container(
        width: 112,
        margin: const EdgeInsets.only(right: 9),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFF28213E),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: active ? mint : Colors.white24, width: active ? 2 : 1),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: active ? Colors.lightBlueAccent : purple, size: 42),
            const SizedBox(height: 7),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(color: active ? Colors.white : Colors.white60, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _roomModeSeatCard(int count, int selected, VoidCallback onTap) {
    final active = count == selected;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: const Color(0xFF343644),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: active ? mint : Colors.white24, width: active ? 2 : 1),
        ),
        child: Column(
          children: [
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: const Color(0xFF101A2A),
                  borderRadius: BorderRadius.circular(13),
                  image: _roomBackground.isNotEmpty
                      ? DecorationImage(image: NetworkImage(_roomBackground), fit: BoxFit.cover)
                      : null,
                ),
                child: Center(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 5,
                    runSpacing: 5,
                    children: List.generate(
                      count,
                      (_) => const Icon(Icons.mic, size: 17, color: Colors.white70),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 7),
            Text('$count Seats', style: const TextStyle(color: Colors.white, fontSize: 14)),
          ],
        ),
      ),
    );
  }


  Future<void> _launchRoomEvent() async {
    if (!_isAdmin) { _toast('Event চালু করতে Owner/Admin হতে হবে।'); return; }
    final controller = TextEditingController(text: 'Room event is live!');
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Launch Room Event'),
        content: TextField(controller: controller, maxLength: 180,
          decoration: const InputDecoration(labelText: 'Event announcement')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('Launch')),
        ],
      ),
    );
    if (value == null || value.isEmpty) { controller.dispose(); return; }
    try {
      await _db.updateRoomSettings(roomId: roomId, announcement: value);
      if (mounted) setState(() => _announcement = value);
      _toast('Room event ঘোষণা করা হয়েছে।');
    } catch (e) { _toast('Event চালু হয়নি: $e'); }
    controller.dispose();
  }

  Future<void> _chooseRoomDecor() async {
    if (!_isAdmin) { _toast('Room Decor পরিবর্তনে Owner/Admin প্রয়োজন।'); return; }
    final theme = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Room Decoration'),
        children: [
          for (final value in ['default', 'gold', 'purple', 'blue', 'green'])
            SimpleDialogOption(onPressed: () => Navigator.pop(ctx, value),
              child: Text(value.toUpperCase())),
        ],
      ),
    );
    if (theme == null) return;
    try {
      await _db.updateRoomSettings(roomId: roomId, theme: theme);
      _toast('Room decor theme সংরক্ষণ হয়েছে।');
    } catch (e) { _toast('Room decor সংরক্ষণ হয়নি: $e'); }
  }

  void _openSeatTools() {
    showModalBottomSheet<void>(
      context: context, backgroundColor: const Color(0xFF24152D),
      builder: (ctx) => SafeArea(child: Wrap(children: [
        ListTile(title: const Text('Seat Tools', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
        ListTile(leading: const Icon(Icons.mic, color: mint), title: const Text('Take an available seat'),
          onTap: () { Navigator.pop(ctx); final free = List.generate(_seatTotal, (i) => i + 1).firstWhere((n) => !_seats.containsKey(n), orElse: () => -1); if (free < 0) _toast('কোনো খালি সিট নেই।'); else _takeSeat(free); }),
        ListTile(leading: const Icon(Icons.exit_to_app, color: Colors.orange), title: const Text('Leave my seat'),
          onTap: () { Navigator.pop(ctx); if (_mySeat > 0) _leaveSeat(); else _toast('আপনি কোনো সিটে বসেননি।'); }),
      ])),
    );
  }

  void _showLuckyNumber() {
    final number = DateTime.now().microsecondsSinceEpoch % 100;
    showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Lucky Number'),
      content: Center(child: Text('$number', style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Colors.deepPurple))),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
    ));
  }

  void _showSeatCounter() {
    final occupied = _seats.length;
    showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Room Counter'),
      content: Text('Occupied seats: $occupied / ${_seatTotal}'),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
    ));
  }

  void _showPublicScreen() {
    showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Public Screen'),
      content: Text(_announcement),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
    ));
  }

  void _openRoomSettings() {
    showModalBottomSheet<void>(context: context, backgroundColor: const Color(0xFF24152D),
      builder: (ctx) => SafeArea(child: Wrap(children: [
        if (_isAdmin) _moreTile(ctx, Icons.campaign, 'Edit announcement', _editAnnouncement),
        if (_isAdmin) _moreTile(ctx, Icons.lock, _locked ? 'Unlock room' : 'Lock room', _toggleLock),
        if (_isAdmin) _moreTile(ctx, Icons.admin_panel_settings, 'Room administration', _openAdminPanel),
        _moreTile(ctx, Icons.emoji_events, 'Room ranking', _openRanking),
      ])));
  }

  Future<void> _showRoomReport() async {
    if (_seats.isEmpty) {
      _toast('Report করার জন্য রুমে কোনো সদস্য সিটে নেই।');
      return;
    }
    final members = _seats.values.toList();
    final controller = TextEditingController();
    String? targetId = members.first['user_id']?.toString();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, refresh) => AlertDialog(
        title: const Text('Report Member'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<String>(
            value: targetId,
            decoration: const InputDecoration(labelText: 'Select member'),
            items: members.map((member) => DropdownMenuItem<String>(
              value: member['user_id']?.toString(),
              child: Text((member['display_name'] ?? 'Member').toString(), overflow: TextOverflow.ellipsis),
            )).toList(),
            onChanged: (value) => refresh(() => targetId = value),
          ),
          TextField(controller: controller, maxLength: 300,
            decoration: const InputDecoration(hintText: 'Describe the issue')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Submit')),
        ],
      )),
    );
    if (submitted == true && targetId != null && controller.text.trim().isNotEmpty) {
      try {
        await _db.reportRoomMember(
          roomId: roomId,
          userId: targetId!,
          reason: controller.text.trim(),
        );
        _toast('Report জমা হয়েছে।');
      } catch (e) { _toast('Report জমা হয়নি: $e'); }
    }
    controller.dispose();
  }

  Widget _moreTile(BuildContext ctx, IconData icon, String title, VoidCallback action) {
    return ListTile(
      leading: Icon(icon, color: mint),
      title: Text(title, style: const TextStyle(color: Colors.white)),
      onTap: () { Navigator.pop(ctx); action(); },
    );
  }

  Future<void> _editAnnouncement() async {
    final controller = TextEditingController(text: _announcement);
    final value = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Announcement'),
        content: TextField(controller: controller, maxLength: 180),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    if (value == null || value.isEmpty) return;
    try {
      await _db.updateRoomSettings(roomId: roomId, announcement: value);
      if (mounted) setState(() => _announcement = value);
    } catch (e) { _toast('Announcement update হয়নি: $e'); }
  }

  Future<void> _toggleLock() async {
    if (!_isAdmin) { _toast('শুধু Owner/Admin রুম Lock করতে পারবেন।'); return; }
    try {
      final next = !_locked;
      await _db.updateRoomSettings(roomId: roomId, isLocked: next);
      if (mounted) setState(() => _locked = next);
    } catch (e) { _toast('Room setting update হয়নি: $e'); }
  }

  Future<void> _openGames() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const GameCenterScreen(),
      ),
    );
  }

  Future<void> _createPk() async {
    try {
      final pkId = await _db.createRoomPk(roomId: roomId);
      _toast('PK Battle তৈরি হয়েছে: $pkId');
    } catch (e) { _toast('PK তৈরি হয়নি: $e'); }
  }

  Future<void> _openRanking() async {
    try {
      final ids = _seats.values
          .map((member) => member['user_id']?.toString())
          .whereType<String>()
          .toSet()
          .toList();
      if (ids.isEmpty) {
        _toast('এখনো কোনো সদস্য মাইক সিটে বসেননি।');
        return;
      }
      final rows = await Supabase.instance.client
          .from('profiles')
          .select('display_name,total_received_coins')
          .inFilter('user_id', ids)
          .order('total_received_coins', ascending: false);
      if (!mounted) return;
      showModalBottomSheet(
        context: context,
        backgroundColor: const Color(0xFF24152D),
        builder: (ctx) => SafeArea(child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(title: Text('Room Seat Ranking', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            ...List<Map<String, dynamic>>.from(rows).asMap().entries.map((entry) {
              final row = entry.value;
              return ListTile(
                leading: CircleAvatar(radius: 14, child: Text('${entry.key + 1}')),
                title: Text('${row['display_name'] ?? 'Member'}', style: const TextStyle(color: Colors.white)),
                trailing: Text('${row['total_received_coins'] ?? 0}', style: const TextStyle(color: mint)),
              );
            }),
          ],
        )),
      );
    } catch (e) { _toast('Ranking লোড হয়নি: $e'); }
  }

  Future<void> _openRedPacket() async {
    try {
      final packets = await _db.getRoomRedPackets(roomId);
      if (!mounted) return;
      showModalBottomSheet(
        context: context,
        backgroundColor: const Color(0xFF24152D),
        builder: (ctx) => SafeArea(child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: const Text('Room Red Packets', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              trailing: _isAdmin ? IconButton(
                icon: const Icon(Icons.add_circle, color: mint),
                onPressed: () { Navigator.pop(ctx); _createRedPacketDialog(); },
              ) : null,
            ),
            if (packets.isEmpty)
              const ListTile(title: Text('No red packet available', style: TextStyle(color: Colors.white70))),
            ...packets.map((packet) => ListTile(
              leading: const Icon(Icons.card_giftcard, color: Colors.pinkAccent),
              title: Text('${packet['message'] ?? 'Red Packet'}', style: const TextStyle(color: Colors.white)),
              subtitle: Text('Coins: ${packet['total_coins'] ?? '—'}', style: const TextStyle(color: Colors.white60)),
              trailing: const Icon(Icons.redeem, color: mint),
              onTap: () async {
                Navigator.pop(ctx);
                try {
                  final id = packet['id']?.toString();
                  if (id == null) throw Exception('Packet ID পাওয়া যায়নি।');
                  final result = await _db.claimRedPacket(id);
                  _toast('Red Packet claim সফল: ${result['claimed_coins'] ?? result}');
                } catch (e) { _toast('Claim হয়নি: $e'); }
              },
            )),
          ],
        )),
      );
    } catch (e) { _toast('Red Packet লোড হয়নি: $e'); }
  }

  Future<void> _createRedPacketDialog() async {
    final coins = TextEditingController(text: '1000');
    final claims = TextEditingController(text: '10');
    final message = TextEditingController(text: 'Good luck!');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Red Packet'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: coins, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Total coins')),
          TextField(controller: claims, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Claims')),
          TextField(controller: message, decoration: const InputDecoration(labelText: 'Message')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Create')),
        ],
      ),
    );
    if (ok == true) {
      try {
        final packetId = await _db.createRedPacket(
          roomId: roomId,
          totalCoins: int.parse(coins.text),
          totalClaims: int.parse(claims.text),
          message: message.text.trim(),
        );
        _toast('Red Packet তৈরি হয়েছে: $packetId');
      } catch (e) { _toast('Red Packet তৈরি হয়নি: $e'); }
    }
    coins.dispose(); claims.dispose(); message.dispose();
  }

  Future<void> _openTreasure() async {
    try {
      final chests = await _db.getRoomTreasureChests(roomId);
      if (!mounted) return;
      showModalBottomSheet(
        context: context,
        backgroundColor: const Color(0xFF24152D),
        builder: (ctx) => SafeArea(child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: const Text('Treasure Chests', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              trailing: _isAdmin ? IconButton(
                icon: const Icon(Icons.add_circle, color: mint),
                onPressed: () { Navigator.pop(ctx); _createTreasureDialog(); },
              ) : null,
            ),
            if (chests.isEmpty)
              const ListTile(title: Text('No treasure available', style: TextStyle(color: Colors.white70))),
            ...chests.map((chest) => ListTile(
              leading: const Icon(Icons.inventory_2, color: Colors.amber),
              title: Text('Treasure Chest', style: const TextStyle(color: Colors.white)),
              subtitle: Text('Coins: ${chest['total_coins'] ?? '—'}', style: const TextStyle(color: Colors.white60)),
              trailing: const Icon(Icons.redeem, color: mint),
              onTap: () async {
                Navigator.pop(ctx);
                try {
                  final id = chest['id']?.toString();
                  if (id == null) throw Exception('Treasure ID পাওয়া যায়নি।');
                  final result = await _db.claimTreasureChest(id);
                  _toast('Treasure claim সফল: ${result['claimed_coins'] ?? result}');
                } catch (e) { _toast('Treasure claim হয়নি: $e'); }
              },
            )),
          ],
        )),
      );
    } catch (e) { _toast('Treasure লোড হয়নি: $e'); }
  }

  Future<void> _createTreasureDialog() async {
    final coins = TextEditingController(text: '1000');
    final winners = TextEditingController(text: '5');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Treasure Chest'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: coins, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Total coins')),
          TextField(controller: winners, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Winners')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Create')),
        ],
      ),
    );
    if (ok == true) {
      try {
        final chestId = await _db.createTreasureChest(
          roomId: roomId,
          totalCoins: int.parse(coins.text),
          totalWinners: int.parse(winners.text),
        );
        _toast('Treasure Chest তৈরি হয়েছে: $chestId');
      } catch (e) { _toast('Treasure তৈরি হয়নি: $e'); }
    }
    coins.dispose(); winners.dispose();
  }

  Future<void> _openAdminPanel() async {
    if (!_isAdmin) return;
    final members = _seats.values.toList();
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF24152D),
      builder: (ctx) => SafeArea(child: ListView(
        shrinkWrap: true,
        children: [
          const ListTile(title: Text('Room Admin Tools', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
          if (members.isEmpty)
            const ListTile(title: Text('No members on seats', style: TextStyle(color: Colors.white70))),
          ...members.map((member) => ListTile(
            leading: CircleAvatar(
              backgroundImage: (member['photo_url']?.toString().isNotEmpty ?? false)
                  ? NetworkImage(member['photo_url'].toString()) : null,
              child: (member['photo_url']?.toString().isNotEmpty ?? false) ? null : const Icon(Icons.person),
            ),
            title: Text('${member['display_name'] ?? 'Member'}', style: const TextStyle(color: Colors.white)),
            subtitle: Text('ID: ${member['public_id'] ?? '—'}', style: const TextStyle(color: Colors.white60)),
            onTap: () { Navigator.pop(ctx); _showMember(member); },
          )),
        ],
      )),
    );
  }

  Future<void> _showPowerOptions() async {
    if (!mounted || _leaving) return;
    final open = !_showForYou;
    setState(() => _showForYou = open);
    if (open) await _loadForYouRooms();
  }

  Future<void> _loadForYouRooms() async {
    if (!mounted) return;
    setState(() => _loadingForYou = true);
    try {
      // Uses the same live_rooms source as the Home Screen.
      final rooms = await _db.getLiveRooms();
      if (!mounted) return;
      setState(() {
        _forYouRooms = rooms
            .where((room) => (room['room_id']?.toString() ?? '').trim().isNotEmpty)
            .toList();
        _loadingForYou = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingForYou = false);
      _toast('For You রুম লোড হয়নি: $e');
    }
  }

  Widget _buildMiniRoom() {
    return Scaffold(
      backgroundColor: const Color(0xFF071323),
      body: SafeArea(
        child: Stack(
          children: [
            // Keep the For You room list visible while this room is minimized.
            if (_showForYou) _buildForYouPanel(),

            // The minimized room remains available as a small in-app bubble.
            Positioned(
              right: _showForYou
                  ? MediaQuery.of(context).size.width * .56 + 8
                  : 16,
              bottom: 28,
              child: Tooltip(
                message: 'Open room',
                child: GestureDetector(
                  onTap: () => setState(() => _isMinimized = false),
                  child: SizedBox(
                    width: 82,
                    height: 92,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF102B27),
                            border: Border.all(color: mint, width: 3),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black54,
                                blurRadius: 14,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: ClipOval(
                            child: _myPhoto.isEmpty
                                ? const Icon(
                                    Icons.graphic_eq_rounded,
                                    color: mint,
                                    size: 34,
                                  )
                                : Image.network(
                                    _myPhoto,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        const Icon(
                                      Icons.graphic_eq_rounded,
                                      color: mint,
                                      size: 34,
                                    ),
                                  ),
                          ),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 12,
                          child: Container(
                            width: 27,
                            height: 27,
                            decoration: BoxDecoration(
                              color: const Color(0xFF16C653),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: const Color(0xFF071323),
                                width: 2,
                              ),
                            ),
                            child: const Icon(
                              Icons.remove_rounded,
                              color: Colors.white,
                              size: 19,
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: -1,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF087D35),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: mint, width: 1),
                            ),
                            child: const Text(
                              'Open Room',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _miniPanelButton(IconData icon, VoidCallback onTap,
      {String? tooltip}) {
    return Tooltip(
      message: tooltip ?? '',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(.10),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white12),
          ),
          child: Icon(icon, color: Colors.white, size: 18),
        ),
      ),
    );
  }

  Widget _buildForYouPanel() {
    return Positioned(
      top: 0,
      right: 0,
      bottom: 0,
      width: MediaQuery.of(context).size.width * .54,
      child: Material(
        color: const Color(0xF51B1214),
        elevation: 18,
        child: SafeArea(
          child: Column(
            children: [
              // Two compact controls stay above the divider, as in the reference.
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 18, 10, 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _miniPanelButton(
                      Icons.picture_in_picture_alt_rounded,
                      () {
                        if (widget.onMinimize != null) {
                          widget.onMinimize!.call();
                          return;
                        }
                        setState(() {
                          _isMinimized = true;
                          _showForYou = true;
                        });
                      },
                      tooltip: 'Minimize room',
                    ),
                    const SizedBox(width: 22),
                    _miniPanelButton(
                      Icons.logout_rounded,
                      _leaveRoom,
                      tooltip: 'Exit room',
                    ),
                  ],
                ),
              ),
              Container(height: 1, color: Colors.white38),
              const Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(18, 13, 8, 10),
                  child: Text(
                    'For you',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: _loadingForYou
                    ? const Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: mint,
                        ),
                      )
                    : _forYouRooms.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.live_tv,
                                      color: Colors.white54, size: 28),
                                  const SizedBox(height: 7),
                                  const Text(
                                    'এখন কোনো Live Room পাওয়া যায়নি',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 11,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  _miniPanelButton(
                                    Icons.refresh,
                                    () async {
                                      setState(() => _loadingForYou = true);
                                      try {
                                        final rooms = await _db.getLiveRooms();
                                        if (!mounted) return;
                                        setState(() {
                                          _forYouRooms = rooms
                                              .where((room) =>
                                                  (room['room_id']?.toString() ?? '')
                                                      .trim()
                                                      .isNotEmpty)
                                              .toList();
                                          _loadingForYou = false;
                                        });
                                      } catch (e) {
                                        if (!mounted) return;
                                        setState(() => _loadingForYou = false);
                                        _toast('Refresh হয়নি: $e');
                                      }
                                    },
                                    tooltip: 'Refresh',
                                  ),
                                ],
                              ),
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: () async {
                              setState(() => _loadingForYou = true);
                              try {
                                final rooms = await _db.getLiveRooms();
                                if (!mounted) return;
                                setState(() {
                                  _forYouRooms = rooms
                                      .where((room) =>
                                          (room['room_id']?.toString() ?? '')
                                              .trim()
                                              .isNotEmpty)
                                      .toList();
                                  _loadingForYou = false;
                                });
                              } catch (_) {
                                if (mounted) {
                                  setState(() => _loadingForYou = false);
                                }
                              }
                            },
                            child: ListView.separated(
                              padding: const EdgeInsets.all(7),
                              itemCount: _forYouRooms.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 9),
                              itemBuilder: (context, index) {
                                final room = _forYouRooms[index];
                                final id =
                                    room['room_id']?.toString() ?? '';
                                final name =
                                    room['room_name']?.toString() ??
                                    room['name']?.toString() ??
                                    'Live Room';
                                final image =
                                    room['room_image_url']?.toString() ?? '';
                                final publicId =
                                    room['public_id']?.toString() ?? '—';
                                return InkWell(
                                  borderRadius: BorderRadius.circular(12),
                                  onTap: () {
                                    setState(() => _showForYou = false);
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => RoomScreen(
                                          roomName: name,
                                          roomID: id,
                                          seatCount: 20,
                                        ),
                                      ),
                                    );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        AspectRatio(
                                          aspectRatio: 1.05,
                                          child: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(9),
                                            child: image.isNotEmpty
                                                ? Image.network(
                                                    image,
                                                    fit: BoxFit.cover,
                                                    errorBuilder:
                                                        (_, __, ___) =>
                                                            _forYouFallback(),
                                                  )
                                                : _forYouFallback(),
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Color(0xFF201820),
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        Text(
                                          'ID: $publicId',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.black54,
                                            fontSize: 9,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        SizedBox(
                                          width: double.infinity,
                                          height: 27,
                                          child: FilledButton(
                                            style: FilledButton.styleFrom(
                                              padding: EdgeInsets.zero,
                                              backgroundColor:
                                                  const Color(0xFF7B1FA2),
                                              visualDensity:
                                                  VisualDensity.compact,
                                            ),
                                            onPressed: () {
                                              setState(
                                                  () => _showForYou = false);
                                              Navigator.of(context).push(
                                                MaterialPageRoute(
                                                  builder: (_) => RoomScreen(
                                                    roomName: name,
                                                    roomID: id,
                                                    seatCount: 20,
                                                  ),
                                                ),
                                              );
                                            },
                                            child: const Text(
                                              'Join',
                                              style: TextStyle(fontSize: 10),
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
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _forYouFallback() {
    return Container(
      color: const Color(0xFF42213D),
      alignment: Alignment.center,
      child: const Icon(Icons.mic, color: Colors.white70, size: 30),
    );
  }

  Future<void> _leaveRoom() async {
    if (_leaving) return;
    setState(() => _leaving = true);
    try {
      await ZegoService.instance.stopTalking();
      await ZegoService.instance.leaveRoom();
      await _db.leaveSeat(roomId);
      try {
        await Supabase.instance.client.rpc('leave_live_room', params: {'p_room_id': roomId});
      } catch (_) {}
    } catch (e) {
      debugPrint('Leave room: $e');
    }
    if (mounted) Navigator.of(context).pop();
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Widget _glassButton(IconData icon, VoidCallback onTap, {Color color = mint}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(40),
      child: Container(
        width: 48, height: 48,
        decoration: BoxDecoration(
          color: glass,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white24),
        ),
        child: Icon(icon, color: color, size: 24),
      ),
    );
  }


  Widget _buildTop() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 2),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => _showMember({
                    'display_name': _myName,
                    'photo_url': _myPhoto,
                    'public_id': _myPublicId,
                    'user_id': _db.currentUserId,
                  }),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: const Color(0xFFFFD76A), width: 2),
                        ),
                        child: CircleAvatar(
                          radius: 21,
                          backgroundColor: const Color(0xFF152A42),
                          backgroundImage: _myPhoto.isEmpty ? null : NetworkImage(_myPhoto),
                          child: _myPhoto.isEmpty
                              ? const Icon(Icons.person, color: Colors.white)
                              : null,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _myName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'UID: $_myPublicId',
                              maxLines: 1,
                              style: const TextStyle(color: Color(0xFFB9C6D6), fontSize: 10),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              _miniPanelButton(
                _speakerOn ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                _toggleSpeaker,
                tooltip: 'Speaker',
              ),
              const SizedBox(width: 5),
              _miniPanelButton(Icons.ios_share_rounded, _showInviteDialog, tooltip: 'Share'),
              const SizedBox(width: 5),
              _miniPanelButton(Icons.power_settings_new_rounded, _showPowerOptions, tooltip: 'Room options'),
            ],
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xCC111C2D),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0x66F6C85D)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(Icons.emoji_events_rounded, color: Color(0xFFFFD34E), size: 18),
                    SizedBox(width: 5),
                    Text('No ranking', style: TextStyle(color: Color(0xFFFFD34E), fontSize: 11)),
                  ],
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE6E8EC),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.person, color: Color(0xFF555B66), size: 17),
                    const SizedBox(width: 5),
                    Text(
                      '${_seats.length + 1}',
                      style: const TextStyle(color: Color(0xFF30343B), fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _seatWidget(int number) {
    final profile = _seats[number];
    final photo = profile?['photo_url']?.toString() ?? '';
    final name = profile?['display_name']?.toString() ?? '';
    final userId = profile?['user_id']?.toString();

    return GestureDetector(
      onTap: () => profile == null ? _takeSeat(number) : _showMember(profile),
      child: SizedBox(
        width: 62,
        child: ValueListenableBuilder<Set<String>>(
          valueListenable: ZegoService.instance.speakingUserIds,
          builder: (context, speakingUsers, _) {
            final speaking = userId != null && speakingUsers.contains(userId);
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 58,
                  height: 58,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      if (profile == null)
                        Positioned.fill(
                          child: CustomPaint(
                            painter: RoyalThronePainter(isHost: number == 1),
                          ),
                        )
                      else
                        Container(
                          width: 54,
                          height: 54,
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: speaking
                                  ? const Color(0xFFB8FF36)
                                  : const Color(0xFFFFD66B),
                              width: speaking ? 2.5 : 2,
                            ),
                            boxShadow: [
                              if (speaking)
                                const BoxShadow(
                                  color: Color(0xAA8DFF22),
                                  blurRadius: 12,
                                  spreadRadius: 2,
                                ),
                            ],
                          ),
                          child: ClipOval(
                            child: photo.isEmpty
                                ? Container(
                                    color: const Color(0xFF26354A),
                                    child: const Icon(Icons.person, color: Colors.white, size: 27),
                                  )
                                : Image.network(
                                    photo,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Icon(Icons.person, color: Colors.white),
                                  ),
                          ),
                        ),
                      ..._floatingReactions
                          .where((reaction) => reaction['seat'] == number)
                          .toList()
                          .asMap()
                          .entries
                          .map((entry) {
                        final reaction = entry.value;
                        final offset = (entry.key % 3 - 1) * 17.0;
                        return Positioned(
                          left: 12 + offset,
                          bottom: 4,
                          child: IgnorePointer(
                            child: TweenAnimationBuilder<double>(
                              key: ValueKey(reaction['id']),
                              tween: Tween(begin: 0, end: 1),
                              duration: Duration(milliseconds: _smoothMode ? 2100 : 1300),
                              curve: Curves.easeOut,
                              builder: (context, value, child) => Opacity(
                                opacity: (1 - value).clamp(0.0, 1.0),
                                child: Transform.translate(
                                  offset: Offset(offset * value, -58 * value),
                                  child: child,
                                ),
                              ),
                              child: Text(
                                reaction['emoji'].toString(),
                                style: const TextStyle(fontSize: 24, shadows: [
                                  Shadow(color: Colors.black54, blurRadius: 5),
                                ]),
                              ),
                            ),
                          ),
                        );
                      }),
                      if (speaking)
                        Positioned(
                          right: -1,
                          bottom: -1,
                          child: Container(
                            width: 19,
                            height: 19,
                            decoration: const BoxDecoration(
                              color: Color(0xFFFFD34E),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.mic, color: Color(0xFF101B2B), size: 12),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  profile == null ? (number == 1 ? 'Host' : 'No.$number') : (name.isEmpty ? 'User' : name),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Color(0xFFBEC9D7), fontSize: 9, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 1),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 0.5),
                  decoration: BoxDecoration(
                    color: const Color(0xAA101B2B),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.favorite, color: Color(0xFFFF4F91), size: 9),
                      SizedBox(width: 2),
                      Text('0', style: TextStyle(color: Colors.white, fontSize: 8)),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSeats() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _seatTotal,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 5,
          mainAxisSpacing: 10,
          crossAxisSpacing: 1,
          childAspectRatio: .86,
        ),
        itemBuilder: (context, index) => Center(child: _seatWidget(index + 1)),
      ),
    );
  }

  Widget _buildRoomText() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 2, 12, 5),
          child: Row(
            children: [
              _feedTabButton('All', 0),
              const SizedBox(width: 18),
              _feedTabButton('Chat', 1),
            ],
          ),
        ),
        if (_roomFeedTab == 0) ...[
          ..._roomGiftFeed.map(_buildWinningCard),
          if (_roomGiftFeed.isEmpty)
            const SizedBox(height: 46),
          if (_roomGiftFeed.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'Live gift activity will appear here',
                style: TextStyle(color: Color(0xFF9AA8BA), fontSize: 10),
              ),
            ),
          ..._messages.take(3).map((m) => _buildChatLine(m)),
        ] else ...[
          ..._messages.map(_buildChatLine),
          if (_messages.isEmpty)
            const Padding(
              padding: EdgeInsets.all(14),
              child: Text('No messages yet', style: TextStyle(color: Colors.white60, fontSize: 11)),
            ),
        ],
      ],
    );
  }

  Widget _feedTabButton(String label, int index) {
    final selected = _roomFeedTab == index;
    return InkWell(
      onTap: () => setState(() => _roomFeedTab = index),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : const Color(0xFF8896A8),
                fontSize: 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
            const SizedBox(height: 3),
            Container(
              width: selected ? 24 : 0,
              height: 2,
              decoration: BoxDecoration(
                color: const Color(0xFFB64AFF),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChatLine(Map<String, dynamic> message) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 13,
            backgroundColor: Color(0xFF27384D),
            child: Icon(Icons.person, color: Colors.white, size: 14),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              '${message['display_name'] ?? 'User'}: ${message['message'] ?? ''}',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontSize: 10),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWinningCard(Map<String, dynamic> gift) {
    final coins = int.tryParse('${gift['coins'] ?? 0}') ?? 0;
    final win = int.tryParse('${gift['win'] ?? 0}') ?? 0;
    final multiplier = gift['multiplier'];
    final hasWin = win > 0;
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 4, 10, 5),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF263C72), Color(0xFF482B70), Color(0xFF9A465D)],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFD66B), width: 1),
        boxShadow: const [BoxShadow(color: Color(0x553A73FF), blurRadius: 7)],
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 13,
            backgroundColor: Color(0xFF152A42),
            child: Icon(Icons.person, color: Colors.white, size: 14),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${gift['sender'] ?? 'Member'}  ${gift['gift'] ?? 'Gift'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                ),
                Text(
                  hasWin
                      ? 'Won $win coins by sending ${gift['gift'] ?? 'gift'}'
                      : "Sent ${gift['gift'] ?? 'gift'} ${coins > 0 ? '($coins coins)' : ''}",
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 10),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (hasWin)
                Text(
                  multiplier == null ? 'WIN' : 'x$multiplier',
                  style: const TextStyle(color: Color(0xFFFFD34E), fontSize: 19, fontWeight: FontWeight.w900),
                )
              else
                Text(
                  coins > 0 ? '$coins' : 'GIFT',
                  style: const TextStyle(color: Color(0xFFFFD34E), fontSize: 15, fontWeight: FontWeight.w900),
                ),
              const Text('Highest', style: TextStyle(color: Color(0xFFFFD34E), fontSize: 8)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRocketPanel() {
    final progress = (_roomGiftTotalCoins / 100000).clamp(0.0, 1.0);
    return Container(
      width: 86,
      margin: const EdgeInsets.only(right: 8, top: 20),
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: const Color(0xAA07182A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x66FFD66B)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🚀', style: TextStyle(fontSize: 35)),
          Text('${(progress * 100).round()}%', style: const TextStyle(color: Color(0xFFFFD34E), fontSize: 13, fontWeight: FontWeight.bold)),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: const Color(0xFF3B3440),
              valueColor: const AlwaysStoppedAnimation(Color(0xFFFFD34E)),
            ),
          ),
          const SizedBox(height: 4),
          const Text('Gift goal', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 8)),
        ],
      ),
    );
  }

  Widget _buildEventBanner() {
    return InkWell(
      onTap: _openGames,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        height: 48,
        margin: const EdgeInsets.fromLTRB(9, 3, 9, 4),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF271C77), Color(0xFF8D35B7), Color(0xFF332A84)]),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: const Color(0xFFFFD66B), width: 1),
        ),
        child: const Row(
          children: [
            SizedBox(width: 8),
            Text('🎮', style: TextStyle(fontSize: 27)),
            SizedBox(width: 7),
            Expanded(
              child: Text('Play Lucky Game & Win', maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
            ),
            Text('EVENT  ›', style: TextStyle(color: Color(0xFFFFD34E), fontSize: 10, fontWeight: FontWeight.bold)),
            SizedBox(width: 9),
          ],
        ),
      ),
    );
  }

  Widget _buildBigGiftBanner() {
    return InkWell(
      onTap: _sendGift,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        height: 48,
        margin: const EdgeInsets.fromLTRB(0, 3, 9, 4),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF8D341B), Color(0xFFD69A31), Color(0xFF65221D)]),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: const Color(0xFFFFD66B)),
        ),
        child: const Row(
          children: [
            Text('🎁', style: TextStyle(fontSize: 25)),
            SizedBox(width: 5),
            Expanded(child: Text('Big Gift\nBig Win', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold))),
          ],
        ),
      ),
    );
  }

  Widget _buildRightShortcuts() {
    return const SizedBox.shrink();
  }


  Widget _bottomAction(IconData icon, VoidCallback action,
      {bool active = false, String? label, Widget? custom}) {
    return Expanded(
      child: InkWell(
        onTap: action,
        borderRadius: BorderRadius.circular(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 39,
              height: 39,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active ? const Color(0xFF211D3B) : const Color(0xAA101A2B),
                border: Border.all(
                  color: active ? const Color(0xFFFFD66B) : const Color(0x66AEB8C9),
                  width: active ? 1.6 : 1,
                ),
                boxShadow: active
                    ? const [BoxShadow(color: Color(0x886D42FF), blurRadius: 10)]
                    : null,
              ),
              child: Center(
                child: custom ?? Icon(
                  icon,
                  color: active ? const Color(0xFFFFD34E) : Colors.white,
                  size: 21,
                ),
              ),
            ),
            if (label != null) ...[
              const SizedBox(height: 2),
              Text(label, style: const TextStyle(color: Colors.white, fontSize: 8)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(4, 5, 4, 3),
      decoration: const BoxDecoration(
        color: Color(0xCC071426),
        border: Border(top: BorderSide(color: Color(0x553D4E6C))),
      ),
      child: Row(
        children: [
          _bottomAction(Icons.chat_bubble_outline, _openChat, label: 'Chat'),
          _bottomAction(Icons.mic_none_rounded, _toggleMic, label: 'Mic', active: _mySeat > 0 && !_muted && !_roomMuted),
          _bottomAction(Icons.emoji_emotions_outlined, _openEmojiPicker, label: 'Emoji'),
          _bottomAction(Icons.card_giftcard_rounded, _sendGift, label: 'Gift', active: true),
          _bottomAction(Icons.sports_esports_rounded, _openGames, label: 'Game'),
          _bottomAction(Icons.mail_outline_rounded, _openChat, label: 'Message'),
          _bottomAction(Icons.grid_view_rounded, _openMore, label: 'Tools'),
        ],
      ),
    );
  }

  Widget _buildRoomContent() {
    return Column(
      children: [
        _buildSeats(),
        const SizedBox(height: 2),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 5,
                child: Container(
                  decoration: const BoxDecoration(
                    color: Color(0x66101B2D),
                    border: Border(top: BorderSide(color: Color(0x334E5F78))),
                  ),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: _buildRoomText(),
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Column(
                  children: [
                    _buildRocketPanel(),
                    const Spacer(),
                  ],
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            Expanded(child: _buildEventBanner()),
            SizedBox(width: 116, child: _buildBigGiftBanner()),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isMinimized) return _buildMiniRoom();
    return Scaffold(
      backgroundColor: const Color(0xFF06162A),
      body: Stack(
        children: [
          Positioned.fill(
            child: _roomBackground.isNotEmpty
                ? Image.network(
                    _roomBackground,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _fallbackBackground(),
                  )
                : _fallbackBackground(),
          ),
          Positioned.fill(child: Container(color: const Color(0x66030D1B))),
          SafeArea(
            child: Column(
              children: [
                _buildTop(),
                const SizedBox(height: 4),
                Expanded(child: _buildRoomContent()),
                _buildBottomBar(),
              ],
            ),
          ),
          ..._floatingReactions.asMap().entries.map((entry) {
            final item = entry.value;
            final offset = (item['id'].toString().hashCode.abs() % 4) * 38.0;
            return Positioned(
              left: 18 + offset,
              bottom: 112,
              child: IgnorePointer(
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(item['id']),
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 1800),
                  builder: (context, value, child) => Opacity(
                    opacity: (1 - value).clamp(0.0, 1.0),
                    child: Transform.translate(offset: Offset(0, -75 * value), child: child),
                  ),
                  child: Text(item['emoji'].toString(), style: const TextStyle(fontSize: 38)),
                ),
              ),
            );
          }),
          ..._floatingGifts.asMap().entries.map((entry) {
            final item = entry.value;
            return Positioned(
              left: 20,
              right: 20,
              bottom: 150 + (entry.key % 2) * 34.0,
              child: IgnorePointer(
                child: TweenAnimationBuilder<double>(
                  key: ValueKey('gift-${item['id']}'),
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 3000),
                  builder: (context, value, child) => Opacity(
                    opacity: (1 - value).clamp(0.0, 1.0),
                    child: Transform.translate(offset: Offset(0, -90 * value), child: child),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(item['emoji'].toString(), style: const TextStyle(fontSize: 42)),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: const Color(0xDD142C4B),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0xFFFFD66B)),
                          ),
                          child: Text(
                            '${item['name']} sent!',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          if (_showForYou && !_isMinimized) _buildForYouPanel(),
          if (_loading)
            Container(
              color: Colors.black45,
              child: const Center(child: CircularProgressIndicator(color: Color(0xFFFFD66B))),
            ),
        ],
      ),
    );
  }


  Widget _fallbackBackground() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF071B34),
            Color(0xFF06172D),
            Color(0xFF0A2340),
            Color(0xFF030E1C),
          ],
        ),
      ),
      child: Stack(
        children: const [
          Positioned(top: 35, left: 15, child: Text('☾', style: TextStyle(color: Color(0xFFFFD66B), fontSize: 76))),
          Positioned(top: 80, right: 25, child: Text('🏮', style: TextStyle(fontSize: 38))),
          Positioned(top: 210, left: 5, child: Text('✦  ·  ✧  ·  ✦', style: TextStyle(color: Color(0x99D5E8FF), fontSize: 20))),
          Positioned(bottom: 170, right: 8, child: Text('🏮', style: TextStyle(fontSize: 42))),
          Positioned(bottom: 75, left: 18, child: Text('✧  ·  ✦  ·  ✧', style: TextStyle(color: Color(0x99D5E8FF), fontSize: 22))),
        ],
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    // Restore normal screen-timeout behavior when leaving the room.
    unawaited(WakelockPlus.disable());
    _seatSub?.cancel();
    _messageSub?.cancel();
    _muteSub?.cancel();
    final giftChannel = _giftChannel;
    if (giftChannel != null) {
      unawaited(Supabase.instance.client.removeChannel(giftChannel));
    }
    _chatController.dispose();
    _chatScroll.dispose();
    super.dispose();
  }
}


class RoyalThronePainter extends CustomPainter {
  final bool isHost;
  RoyalThronePainter({required this.isHost});

  @override
  void paint(Canvas canvas, Size size) {
    final gold = const Color(0xFFFFD66B);
    final deepGold = const Color(0xFF9B5B12);
    final red = const Color(0xFFB51222);
    final fill = Paint()..style = PaintingStyle.fill;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..color = gold;

    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(center, size.width * .47, Paint()
      ..color = const Color(0xFF07182A)
      ..style = PaintingStyle.fill);
    canvas.drawCircle(center, size.width * .46, stroke);
    canvas.drawCircle(center, size.width * .40, Paint()
      ..color = deepGold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1);

    final chairColor = isHost ? red : const Color(0xFFE8A72B);
    fill.color = chairColor;
    final back = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * .32, size.height * .28, size.width * .36, size.height * .39),
      Radius.circular(size.width * .10),
    );
    canvas.drawRRect(back, fill);
    canvas.drawRRect(back, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = gold);

    // Crown points and ornate top rail.
    final crown = Path()
      ..moveTo(size.width * .28, size.height * .35)
      ..lineTo(size.width * .25, size.height * .15)
      ..lineTo(size.width * .39, size.height * .25)
      ..lineTo(size.width * .50, size.height * .09)
      ..lineTo(size.width * .61, size.height * .25)
      ..lineTo(size.width * .75, size.height * .15)
      ..lineTo(size.width * .72, size.height * .35)
      ..close();
    canvas.drawPath(crown, Paint()..color = gold);
    canvas.drawPath(crown, Paint()..style
