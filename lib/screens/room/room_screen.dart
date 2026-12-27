import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../services/room_data_service.dart';
import '../../services/zego_service.dart';

/// Fresh Live room screen redesigned to follow the supplied purple-flower
/// seaside reference. ZegoService is intentionally used without changing it.
class RoomScreen extends StatefulWidget {
  final String roomName;
  final String roomID;
  final int seatCount;

  const RoomScreen({
    super.key,
    this.roomName = 'Fresh Live',
    this.roomID = '',
    this.seatCount = 8,
  });

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  static const Color purple = Color(0xFFB85AE8);
  static const Color mint = Color(0xFF9EF4D7);
  static const Color glass = Color(0x66201828);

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

  String _myName = 'Fresh Live User';
  String _myPhoto = '';
  String _myPublicId = '—';
  String _roomBackground = '';
  String _announcement = 'Welcome to the party';
  int _mySeat = -1;
  int _coins = 0;

  Map<int, Map<String, dynamic>> _seats = {};
  List<Map<String, dynamic>> _messages = [];

  StreamSubscription<List<Map<String, dynamic>>>? _seatSub;
  StreamSubscription<List<Map<String, dynamic>>>? _messageSub;
  StreamSubscription<List<Map<String, dynamic>>>? _muteSub;

  @override
  void initState() {
    super.initState();
    _start();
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
      }

      await ZegoService.instance.joinRoom(
        roomID: roomId,
        userID: user.id,
        userName: _myName,
      );

      await Supabase.instance.client.rpc(
        'join_live_room',
        params: {'p_room_id': roomId},
      );

      await _loadSeats();
      _listenSeats();
      _listenMessages();
      _listenMutes();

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
      setState(() => _messages = rows);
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

  Future<void> _takeSeat(int number) async {
    if (_leaving) return;
    final occupied = _seats[number];
    if (occupied != null) {
      _showMember(occupied);
      return;
    }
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
    if (_mySeat < 1 || !ZegoService.instance.isPublishing) {
      _toast('আগে একটি মাইক সিটে বসুন।');
      return;
    }
    try {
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

  Future<void> _sendGift() async {
    final currentSeat = _mySeat > 0 ? _seats[_mySeat] : null;
    final target = currentSeat == null
        ? null
        : currentSeat['user_id']?.toString();
    final receiver = target ?? Supabase.instance.client.auth.currentUser?.id;
    if (receiver == null) return;
    final choice = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: const Color(0xFF24152D),
      builder: (ctx) => SafeArea(child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Padding(padding: EdgeInsets.all(16), child: Text(
            'Send a Gift', style: TextStyle(color: Colors.white, fontSize: 18),
          )),
          for (final item in const [( 'Rose 🌹', 100), ('Heart 💖', 500), ('Flower 💐', 1000), ('Love 💝', 2000)])
            ListTile(
              title: Text(item.$1, style: const TextStyle(color: Colors.white)),
              trailing: Text('${item.$2} coins', style: const TextStyle(color: mint)),
              onTap: () => Navigator.pop(ctx, item.$2),
            ),
        ],
      )),
    );
    if (choice == null) return;
    final name = switch (choice) {100 => 'Rose', 500 => 'Heart', 1000 => 'Flower', _ => 'Love'};
    try {
      await _db.sendGift(
        receiverId: receiver,
        roomId: roomId,
        giftName: name,
        coinAmount: choice,
      );
      _toast('$name gift পাঠানো হয়েছে।');
    } catch (e) {
      _toast('Gift পাঠানো যায়নি: $e');
    }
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
          const SizedBox(height: 14),
          Wrap(spacing: 10, children: [
            OutlinedButton.icon(onPressed: () { Navigator.pop(ctx); _sendGift(); },
              icon: const Icon(Icons.card_giftcard), label: const Text('Gift')),
            if (_isAdmin && member['user_id']?.toString() != _db.currentUserId)
              OutlinedButton.icon(
                onPressed: () async {
                  try {
                    await _db.setRoomMute(roomId: roomId, userId: member['user_id'].toString(), muted: true);
                    if (ctx.mounted) Navigator.pop(ctx);
                  } catch (e) { _toast('$e'); }
                },
                icon: const Icon(Icons.mic_off), label: const Text('Mute'),
              ),
          ]),
        ]),
      )),
    );
  }

  void _openMusic() {
    showDialog(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF24152D),
      title: const Text('Room Music', style: TextStyle(color: Colors.white)),
      content: const Text(
        'Room music queue service is available. Add tracks from the room music controls.',
        style: TextStyle(color: Colors.white70),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
    ));
  }

  void _openMore() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF24152D),
      builder: (ctx) => SafeArea(child: Wrap(children: [
        _moreTile(ctx, Icons.campaign, 'Announcement', _editAnnouncement),
        _moreTile(ctx, Icons.lock, _locked ? 'Unlock room' : 'Lock room', _toggleLock),
        _moreTile(ctx, Icons.emoji_events, 'Room ranking', () => _toast('Ranking panel')),
        _moreTile(ctx, Icons.card_giftcard, 'Treasure / Red packet', () => _toast('Treasure controls')),
        _moreTile(ctx, Icons.admin_panel_settings, 'Room admin', () => _toast('Admin controls')),
      ])),
    );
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

  void _openGames() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF24152D),
      builder: (ctx) => SafeArea(child: Wrap(children: [
        ListTile(
          leading: const Text('🎮', style: TextStyle(fontSize: 26)),
          title: const Text('Greedy Game', style: TextStyle(color: Colors.white)),
          subtitle: const Text('Open the Game tab to play', style: TextStyle(color: Colors.white60)),
          onTap: () { Navigator.pop(ctx); _toast('Game Center খুলতে নিচের Game tab ব্যবহার করুন।'); },
        ),
        ListTile(
          leading: const Icon(Icons.sports_kabaddi, color: mint),
          title: const Text('PK Battle', style: TextStyle(color: Colors.white)),
          onTap: () { Navigator.pop(ctx); _toast('PK Battle'); },
        ),
      ])),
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
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Row(children: [
        Expanded(
          child: InkWell(
            onTap: () => _showMember({
              'display_name': _myName, 'photo_url': _myPhoto, 'public_id': _myPublicId,
              'user_id': _db.currentUserId,
            }),
            child: Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(color: glass, borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                CircleAvatar(radius: 25, backgroundImage: _myPhoto.isEmpty ? null : NetworkImage(_myPhoto),
                  child: _myPhoto.isEmpty ? const Icon(Icons.person) : null),
                const SizedBox(width: 9),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_myName, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                  Text('ID : $_myPublicId', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ])),
              ]),
            ),
          ),
        ),
        const SizedBox(width: 8),
        _glassButton(Icons.music_note, _openMusic, color: purple),
        const SizedBox(width: 6),
        _glassButton(Icons.grid_view_rounded, _openMore),
        const SizedBox(width: 6),
        _glassButton(Icons.refresh, _loadSeats),
        const SizedBox(width: 6),
        _glassButton(Icons.power_settings_new, _leaveRoom, color: Colors.white),
      ]),
    );
  }

  Widget _seatWidget(int number) {
    final profile = _seats[number];
    final photo = profile?['photo_url']?.toString() ?? '';
    final name = profile?['display_name']?.toString() ?? '';
    final isHost = number == 3 && _isOwner && profile == null;
    final speaking = profile != null &&
        ZegoService.instance.speakingUserIds.value.contains(profile['user_id']?.toString());
    return GestureDetector(
      onTap: () => profile == null ? _takeSeat(number) : _showMember(profile),
      child: SizedBox(
        width: 76,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Stack(alignment: Alignment.center, children: [
            Container(
              width: 68, height: 68,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(.12),
                border: Border.all(
                  color: speaking ? const Color(0xFF53FFB5) : Colors.white.withOpacity(.18),
                  width: speaking ? 3 : 1,
                ),
                boxShadow: speaking ? [const BoxShadow(color: mint, blurRadius: 15)] : null,
              ),
              child: profile == null
                  ? const Icon(Icons.chair_alt_rounded, color: mint, size: 42)
                  : Padding(
                      padding: const EdgeInsets.all(5),
                      child: ClipOval(
                        child: photo.isEmpty
                            ? Container(color: const Color(0xFF704B79), child: const Icon(Icons.person, color: Colors.white, size: 35))
                            : Image.network(photo, fit: BoxFit.cover),
                      ),
                    ),
            ),
            if (isHost)
              const Positioned(top: -2, child: Icon(Icons.workspace_premium, color: Colors.amber, size: 22)),
            if (profile != null)
              Positioned(right: 0, bottom: 0, child: CircleAvatar(
                radius: 10, backgroundColor: Colors.black87,
                child: Icon(
                  profile['user_id'] == _db.currentUserId
                      ? (_muted || _roomMuted ? Icons.mic_off : Icons.mic)
                      : Icons.mic,
                  color: mint, size: 13,
                ),
              )),
          ]),
          const SizedBox(height: 5),
          Text(profile == null ? '$number' : (name.isEmpty ? 'User' : name),
            maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
          if (profile != null && profile['user_id'] == _db.currentUserId)
            const Text('You', style: TextStyle(color: mint, fontSize: 10)),
        ]),
      ),
    );
  }

  Widget _buildSeats() {
    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
          decoration: BoxDecoration(color: const Color(0xCC005C4A), borderRadius: BorderRadius.circular(22)),
          child: const Text('🎁  0', style: TextStyle(color: Colors.amber, fontSize: 16, fontWeight: FontWeight.bold)),
        ),
        const Text('No one', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.bold)),
        _glassButton(Icons.bar_chart, () => _toast('Room statistics')),
      ]),
      const SizedBox(height: 36),
      Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
        _seatWidget(1), _seatWidget(2), _seatWidget(3), _seatWidget(4),
      ]),
      const SizedBox(height: 38),
      Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
        _seatWidget(5), _seatWidget(6), _seatWidget(7), _seatWidget(8),
      ]),
      if (_mySeat > 0)
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _leaveSeat,
            icon: const Icon(Icons.exit_to_app, color: Colors.orangeAccent, size: 16),
            label: const Text('Leave seat', style: TextStyle(color: Colors.orangeAccent)),
          ),
        ),
    ]);
  }

  Widget _buildRoomText() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 24, 18, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text(
          'Welcome to join the live. Any content related to porn, violence, gambling, illegal dealing will be banned.',
          style: TextStyle(color: Color(0xFF35F5B0), fontSize: 15, height: 1.45, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 34),
        Text('Announcement : $_announcement',
          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 24),
        if (_messages.isNotEmpty)
          Row(children: [
            const CircleAvatar(radius: 20, backgroundColor: purple, child: Icon(Icons.person, color: Colors.white)),
            const SizedBox(width: 9),
            Expanded(child: Text(
              '${_messages.last['display_name'] ?? 'Member'}  Joined',
              style: const TextStyle(color: Color(0xFFB9F75C), fontSize: 16, fontWeight: FontWeight.bold),
            )),
          ]),
        const SizedBox(height: 12),
        ..._messages.take(3).map((m) => Padding(
          padding: const EdgeInsets.only(bottom: 7),
          child: Text(
            '${m['display_name'] ?? 'User'}: ${m['message'] ?? ''}',
            maxLines: 2, overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 13),
          ),
        )),
      ]),
    );
  }

  Widget _buildRightShortcuts() {
    return Positioned(
      right: 8, bottom: 118,
      child: Column(children: [
        _glassButton(Icons.sports_esports, _openGames, color: mint),
        const SizedBox(height: 14),
        _glassButton(Icons.flight_takeoff, () => _toast('Room activity')),
      ]),
    );
  }

  Widget _bottomAction(IconData icon, VoidCallback action, {bool active = false}) {
    return Expanded(child: Center(child: InkWell(
      onTap: action,
      borderRadius: BorderRadius.circular(40),
      child: Container(
        width: 58, height: 58,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: active ? const Color(0xFF6637E8) : glass,
          border: Border.all(color: Colors.white24),
          boxShadow: active ? [const BoxShadow(color: purple, blurRadius: 12)] : null,
        ),
        child: Icon(icon, color: active ? Colors.amber : mint, size: 29),
      ),
    )));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF24152D),
      body: Stack(children: [
        Positioned.fill(
          child: _roomBackground.isNotEmpty
              ? Image.network(_roomBackground, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => _fallbackBackground())
              : _fallbackBackground(),
        ),
        Positioned.fill(child: Container(color: Colors.black.withOpacity(.24))),
        SafeArea(child: Column(children: [
          _buildTop(),
          const SizedBox(height: 20),
          Expanded(child: Stack(children: [
            SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 105),
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: _buildSeats(),
                ),
                _buildRoomText(),
              ]),
            ),
            _buildRightShortcuts(),
          ])),
          Container(
            padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
            decoration: BoxDecoration(
              color: const Color(0x7720162B),
              border: Border(top: BorderSide(color: Colors.white.withOpacity(.12))),
            ),
            child: Row(children: [
              _bottomAction(Icons.chat_bubble, _openChat),
              _bottomAction(Icons.card_giftcard, _sendGift, active: true),
              _bottomAction(_speakerOn ? Icons.volume_up : Icons.volume_off, _toggleSpeaker),
              _bottomAction(_muted || _roomMuted ? Icons.mic_off : Icons.mic, _toggleMic),
              _bottomAction(Icons.emoji_emotions, () {
                _chatController.text = '😊';
                _openChat();
              }),
              _bottomAction(Icons.grid_view_rounded, _openMore),
            ]),
          ),
        ])),
        if (_loading)
          Container(
            color: Colors.black45,
            child: const Center(child: CircularProgressIndicator(color: mint)),
          ),
      ]),
    );
  }

  Widget _fallbackBackground() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Color(0xFF24142F), Color(0xFF526B79), Color(0xFF123E48), Color(0xFF21172C)],
        ),
      ),
      child: const Stack(children: [
        Positioned(top: 12, left: 5, child: Text('💜 🌸 🌿 🌸 💜', style: TextStyle(fontSize: 30))),
        Positioned(top: 90, right: -10, child: Text('🌺 🌿 🌺', style: TextStyle(fontSize: 30))),
        Positioned(bottom: 130, left: -8, child: Text('🌸 💜 🌿', style: TextStyle(fontSize: 34))),
        Positioned(bottom: 18, right: 8, child: Text('🌺 🌸', style: TextStyle(fontSize: 28))),
      ]),
    );
  }

  @override
  void dispose() {
    _seatSub?.cancel();
    _messageSub?.cancel();
    _muteSub?.cancel();
    _chatController.dispose();
    _chatScroll.dispose();
    super.dispose();
  }
}
