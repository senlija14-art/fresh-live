import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zego_uikit/zego_uikit.dart';
import 'package:zego_uikit_prebuilt_live_audio_room/zego_uikit_prebuilt_live_audio_room.dart';

class RoomScreen extends StatefulWidget {
  final String roomId;
  final String roomName;
  final int seatCount;
  final bool isHost;

  const RoomScreen({
    super.key,
    required this.roomId,
    this.roomName = 'Fresh Live',
    this.seatCount = 12,
    this.isHost = false,
  });

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  static const int _zegoAppId = 169319773;
  static const String _tokenFunctionName = 'zego-room-token';

  static const Color _purpleTop = Color(0xFF180027);
  static const Color _purpleMid = Color(0xFF39005E);
  static const Color _purpleBottom = Color(0xFF210039);
  static const Color _gold = Color(0xFFFFD66B);

  final SupabaseClient _supabase = Supabase.instance.client;
  final ValueNotifier<Map<String, String>> _avatarUrls =
      ValueNotifier<Map<String, String>>({});

  bool _loading = true;
  bool _leaving = false;
  bool _roomJoined = false;
  String? _error;
  String _userName = 'Fresh Live User';
  String _zegoToken = '';
  String _zegoUserId = '';
  bool _isHost = false;
  int _memberCount = 0;

  @override
  void initState() {
    super.initState();
    _initializeRoom();
  }

  Future<void> _initializeRoom() async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) throw Exception('Please login first.');
      if (widget.roomId.trim().isEmpty) {
        throw Exception('Room ID is missing.');
      }

      final permission = await Permission.microphone.request();
      if (!permission.isGranted) {
        throw Exception(
          'Microphone permission is required to speak in the room.',
        );
      }

      final profile = await _supabase
          .from('profiles')
          .select('display_name, photo_url')
          .eq('id', user.id)
          .maybeSingle();

      final displayName = profile?['display_name']?.toString().trim() ?? '';
      _userName = displayName.isNotEmpty ? displayName : 'Fresh Live User';

      final photoUrl = profile?['photo_url']?.toString() ?? '';
      if (photoUrl.trim().isNotEmpty) {
        _avatarUrls.value = {
          ..._avatarUrls.value,
          user.id.replaceAll('-', '_'): photoUrl,
        };
      }

      final room = await _supabase
          .from('live_rooms')
          .select('owner_id, seat_count')
          .eq('room_id', widget.roomId)
          .maybeSingle();

      if (room == null) throw Exception('Room not found.');
      _isHost = widget.isHost || room['owner_id']?.toString() == user.id;

      final response = await _supabase.functions.invoke(
        _tokenFunctionName,
        body: {
          'room_id': widget.roomId,
          'user_id': user.id,
          'user_name': _userName,
        },
      );

      if (response.status != 200 || response.data == null) {
        throw Exception('Could not get voice room token.');
      }

      final data = Map<String, dynamic>.from(response.data);
      final returnedAppId = int.tryParse(
        data['app_id']?.toString() ?? data['appId']?.toString() ?? '',
      );

      if (returnedAppId != _zegoAppId) {
        throw Exception('ZEGOCLOUD App ID does not match.');
      }

      final returnedRoomId = data['room_id']?.toString();
      if (returnedRoomId != null && returnedRoomId != widget.roomId) {
        throw Exception('ZEGOCLOUD room ID does not match.');
      }

      final token = (
        data['token'] ?? data['zego_token'] ?? data['zegoToken']
      )?.toString();

      if (token == null || !token.startsWith('04')) {
        throw Exception('Invalid ZEGOCLOUD token.');
      }

      _zegoToken = token;
      _zegoUserId =
          data['user_id']?.toString().trim().isNotEmpty == true
              ? data['user_id'].toString()
              : user.id.replaceAll('-', '_');

      await _supabase.rpc(
        'join_live_room',
        params: {'p_room_id': widget.roomId},
      );
      _roomJoined = true;

      await _refreshMemberCount();
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _refreshMemberCount() async {
    try {
      final result = await _supabase
          .from('live_room_members')
          .select('user_id')
          .eq('room_id', widget.roomId);
      if (!mounted) return;
      setState(() => _memberCount = result.length);
    } catch (e) {
      debugPrint('Member count loading error: $e');
    }
  }

  Future<void> _loadSeatAvatars(
    Map<int, ZegoUIKitUser> takenSeats,
  ) async {
    final zegoIds = takenSeats.values
        .map((user) => user.id)
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    if (zegoIds.isEmpty) return;

    final profileIds = zegoIds.map((id) => id.replaceAll('_', '-')).toList();
    try {
      final result = await _supabase
          .from('profiles')
          .select('id, photo_url')
          .inFilter('id', profileIds);
      if (!mounted) return;

      final updated = Map<String, String>.from(_avatarUrls.value);
      for (final row in result) {
        final id = row['id']?.toString() ?? '';
        final photo = row['photo_url']?.toString() ?? '';
        if (id.isEmpty) continue;
        final zegoId = id.replaceAll('-', '_');
        if (photo.trim().isNotEmpty) {
          updated[zegoId] = photo;
        } else {
          updated.remove(zegoId);
        }
      }
      _avatarUrls.value = updated;
    } catch (e) {
      debugPrint('Seat avatar loading error: $e');
    }
  }

  Widget? _buildSeatAvatar(
    BuildContext context,
    Size size,
    ZegoUIKitUser? user,
    Map<String, dynamic> extraInfo,
  ) {
    if (user == null) return null;
    return ValueListenableBuilder<Map<String, String>>(
      valueListenable: _avatarUrls,
      builder: (context, avatars, child) {
        final photoUrl = avatars[user.id];
        if (photoUrl == null || photoUrl.trim().isEmpty) {
          return _defaultAvatar(size, user.name);
        }
        return ClipOval(
          child: SizedBox(
            width: size.width,
            height: size.height,
            child: Image.network(
              photoUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  _defaultAvatar(size, user.name),
            ),
          ),
        );
      },
    );
  }

  Widget _defaultAvatar(Size size, String name) {
    final initial = name.trim().isNotEmpty
        ? name.trim()[0].toUpperCase()
        : '?';
    return Container(
      width: size.width,
      height: size.height,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: Color(0xFF603A91),
      ),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          color: Colors.white,
          fontSize: size.width * 0.42,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildSeatForeground(
    BuildContext context,
    Size size,
    ZegoUIKitUser? user,
    Map<String, dynamic> extraInfo,
  ) {
    if (user == null) return const SizedBox.shrink();
    return Positioned(
      top: 0,
      right: 0,
      child: Container(
        width: 21,
        height: 21,
        decoration: BoxDecoration(
          color: const Color(0xFF21102E),
          shape: BoxShape.circle,
          border: Border.all(color: _gold, width: 1),
        ),
        alignment: Alignment.center,
        child: SizedBox(
          width: 16,
          height: 16,
          child: ZegoMicrophoneStateIcon(targetUser: user),
        ),
      ),
    );
  }

  List<ZegoLiveAudioRoomLayoutRowConfig> _makeRows() {
    const allowedSeats = [10, 12, 15, 20, 30];
    final count = allowedSeats.contains(widget.seatCount)
        ? widget.seatCount
        : 12;
    final rows = <ZegoLiveAudioRoomLayoutRowConfig>[];
    var remaining = count;
    while (remaining > 0) {
      final rowCount = remaining >= 5 ? 5 : remaining;
      rows.add(
        ZegoLiveAudioRoomLayoutRowConfig(
          count: rowCount,
          alignment: ZegoLiveAudioRoomLayoutAlignment.spaceAround,
        ),
      );
      remaining -= rowCount;
    }
    return rows;
  }

  Future<void> _leaveRoom() async {
    if (_leaving || !_roomJoined) return;
    _leaving = true;
    _roomJoined = false;
    try {
      await _supabase.rpc(
        'leave_live_room',
        params: {'p_room_id': widget.roomId},
      );
    } catch (e) {
      debugPrint('Leave room error: $e');
    }
  }

  Future<void> _exitRoom() async {
    await _leaveRoom();
    if (mounted) Navigator.of(context).pop();
  }

  void _showRoomInfo() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF2B0644),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'ROOM INFORMATION',
                style: TextStyle(
                  color: _gold,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 14),
              _infoLine('Room', widget.roomName),
              _infoLine('Room ID', widget.roomId),
              _infoLine('Members', '$_memberCount'),
              _infoLine('Voice seats', '${widget.seatCount}'),
              _infoLine('Your role', _isHost ? 'Host' : 'Member'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(
            width: 95,
            child: Text(label, style: const TextStyle(color: Colors.white60)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _roomHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 5, 8, 9),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2B0644), Color(0xFF4B087A)],
        ),
        border: Border(
          bottom: BorderSide(color: _gold.withValues(alpha: 0.55)),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: _exitRoom,
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            tooltip: 'Leave room',
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.roomName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _gold,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'ID: ${widget.roomId}  •  $_memberCount members',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _showRoomInfo,
            icon: const Icon(Icons.info_outline_rounded, color: _gold),
            tooltip: 'Room information',
          ),
          if (_isHost)
            IconButton(
              onPressed: _showRoomInfo,
              icon: const Icon(Icons.settings_rounded, color: _gold),
              tooltip: 'Room settings',
            ),
        ],
      ),
    );
  }

  Widget _errorScreen() {
    return Scaffold(
      backgroundColor: _purpleBottom,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [_purpleTop, _purpleMid, _purpleBottom],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline_rounded,
                  color: Colors.redAccent,
                  size: 42,
                ),
                const SizedBox(height: 12),
                Text(
                  _error ?? 'Something went wrong.',
                  style: const TextStyle(color: Colors.white),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF9200D8),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    setState(() {
                      _loading = true;
                      _error = null;
                      _leaving = false;
                      _roomJoined = false;
                    });
                    _initializeRoom();
                  },
                  child: const Text('RETRY'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  child: const Text(
                    'GO BACK',
                    style: TextStyle(color: _gold),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _leaveRoom();
    _avatarUrls.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: _purpleBottom,
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [_purpleTop, _purpleMid, _purpleBottom],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: const Center(
            child: CircularProgressIndicator(color: _gold),
          ),
        ),
      );
    }

    if (_error != null) return _errorScreen();

    final config = _isHost
        ? ZegoUIKitPrebuiltLiveAudioRoomConfig.host()
        : ZegoUIKitPrebuiltLiveAudioRoomConfig.audience();

    config.seat.hostIndexes = [0];
    config.seat.closeWhenJoining = false;
    config.seat.showSoundWaveInAudioMode = false;
    config.seat.layout.rowConfigs = _makeRows();
    config.seat.layout.rowSpacing = 18;
    config.seat.avatarBuilder = _buildSeatAvatar;
    config.seat.keepOriginalForeground = true;
    config.seat.foregroundBuilder = _buildSeatForeground;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _exitRoom();
      },
      child: Scaffold(
        backgroundColor: _purpleBottom,
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [_purpleTop, _purpleMid, _purpleBottom],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                _roomHeader(),
                Expanded(
                  child: ZegoUIKitPrebuiltLiveAudioRoom(
                    appID: _zegoAppId,
                    token: _zegoToken,
                    userID: _zegoUserId,
                    userName: _userName,
                    roomID: widget.roomId,
                    config: config,
                    events: ZegoUIKitPrebuiltLiveAudioRoomEvents(
                      seat: ZegoLiveAudioRoomSeatEvents(
                        onChanged: (takenSeats, untakenSeats) {
                          _loadSeatAvatars(takenSeats);
                        },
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
  }
}
