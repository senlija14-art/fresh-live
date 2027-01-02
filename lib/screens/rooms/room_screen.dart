
import 'dart:async';
import 'dart:math' as math;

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
    this.seatCount = 10,
    this.isHost = false,
  });

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  static const int _zegoAppId = 169319773;
  static const String _tokenFunctionName = 'zego-room-token';

  static const Color _gold = Color(0xFFFFD54F);
  static const Color _navy = Color(0xFF06163B);
  static const Color _purple = Color(0xFF32165C);

  final SupabaseClient _supabase = Supabase.instance.client;

  final ValueNotifier<Map<String, String>> _avatarUrls =
      ValueNotifier<Map<String, String>>({});

  bool _loading = true;
  bool _leaving = false;
  bool _roomJoined = false;
  bool _isHost = false;
  bool _seatRequestSent = false;
  bool _seatSyncRunning = false;

  int? _lastSyncedSeatNumber;
  int? _pendingSeatNumber;

  String? _error;

  String _userName = 'Fresh Live User';
  String _roomName = 'Fresh Live Room';
  String _zegoToken = '';
  String _zegoUserId = '';
  String _photoUrl = '';
  String _publicId = '';

  int _memberCount = 0;
  int _selectedTab = 0;

  int get _seatCount =>
      [10, 12, 15, 20, 30].contains(widget.seatCount)
          ? widget.seatCount
          : 10;

  int get _hostSeatIndex {
    if (_seatCount >= 8) return 7;
    return _seatCount ~/ 2;
  }

  @override
  void initState() {
    super.initState();
    _initializeRoom();
  }

  Future<void> _initializeRoom() async {
    try {
      final user = _supabase.auth.currentUser;

      if (user == null) {
        throw Exception('Please login first.');
      }

      if (widget.roomId.trim().isEmpty) {
        throw Exception('Room ID is missing.');
      }

      final permission = await Permission.microphone.request();

      if (!permission.isGranted) {
        throw Exception('Microphone permission is required.');
      }

      final profile = await _supabase
          .from('profiles')
          .select('display_name, photo_url')
          .eq('id', user.id)
          .maybeSingle();

      final name =
          profile?['display_name']?.toString().trim() ?? '';

      _userName = name.isEmpty ? 'Fresh Live User' : name;
      _photoUrl = profile?['photo_url']?.toString() ?? '';

      if (_photoUrl.isNotEmpty) {
        _avatarUrls.value = {
          ..._avatarUrls.value,
          user.id.replaceAll('-', '_'): _photoUrl,
        };
      }

      final room = await _supabase
          .from('live_rooms')
          .select('room_name, owner_id, seat_count')
          .eq('room_id', widget.roomId)
          .maybeSingle();

      if (room == null) {
        throw Exception('Room not found.');
      }

      final savedRoomName =
          (room['room_name'] ?? '').toString().trim();

      _roomName = savedRoomName.isNotEmpty
          ? savedRoomName
          : widget.roomName;

      _isHost = widget.isHost ||
          room['owner_id']?.toString() == user.id;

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

      final appId = int.tryParse(
        data['app_id']?.toString() ??
            data['appId']?.toString() ??
            '',
      );

      if (appId != _zegoAppId) {
        throw Exception('ZEGOCLOUD App ID does not match.');
      }

      final returnedRoomId = data['room_id']?.toString();

      if (returnedRoomId != null &&
          returnedRoomId != widget.roomId) {
        throw Exception('ZEGOCLOUD room ID does not match.');
      }

      final token = (
        data['token'] ??
        data['zego_token'] ??
        data['zegoToken']
      )?.toString();

      if (token == null || !token.startsWith('04')) {
        throw Exception('Invalid ZEGOCLOUD token.');
      }

      _zegoToken = token;

      final returnedUserId =
          data['user_id']?.toString().trim() ?? '';

      _zegoUserId = returnedUserId.isNotEmpty
          ? returnedUserId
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
      final rows = await _supabase
          .from('live_room_members')
          .select('user_id')
          .eq('room_id', widget.roomId);

      if (mounted) {
        setState(() => _memberCount = rows.length);
      }
    } catch (e) {
      debugPrint('Member count error: $e');
    }
  }

  Future<void> _loadSeatAvatars(
    Map<int, ZegoUIKitUser> takenSeats,
  ) async {
    final ids = takenSeats.values
        .map((u) => u.id)
        .where((id) => id.isNotEmpty)
        .map((id) => id.replaceAll('_', '-'))
        .toSet()
        .toList();

    if (ids.isEmpty) return;

    try {
      final rows = await _supabase
          .from('profiles')
          .select('id, photo_url')
          .inFilter('id', ids);

      if (!mounted) return;

      final updated = Map<String, String>.from(_avatarUrls.value);

      for (final row in rows) {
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
      debugPrint('Avatar loading error: $e');
    }
  }

  Future<void> _syncLocalSeatToDatabase(
    Map<int, ZegoUIKitUser> takenSeats,
  ) async {
    if (!_roomJoined || _leaving) return;

    int? localSeatNumber;

    for (final entry in takenSeats.entries) {
      if (entry.value.id == _zegoUserId) {
        localSeatNumber = entry.key + 1;
        break;
      }
    }

    _pendingSeatNumber = localSeatNumber;

    if (_seatSyncRunning) return;

    _seatSyncRunning = true;

    try {
      while (_roomJoined && !_leaving) {
        final targetSeat = _pendingSeatNumber;

        if (targetSeat == _lastSyncedSeatNumber) break;

        try {
          if (targetSeat == null) {
            await _supabase.rpc(
              'leave_room_seat',
              params: {'p_room_id': widget.roomId},
            );
            _lastSyncedSeatNumber = null;
          } else {
            await _supabase.rpc(
              'take_room_seat',
              params: {
                'p_room_id': widget.roomId,
                'p_seat_number': targetSeat,
              },
            );
            _lastSyncedSeatNumber = targetSeat;
          }
        } catch (e) {
          debugPrint('Seat sync error: $e');
          break;
        }

        if (_pendingSeatNumber == _lastSyncedSeatNumber) break;
      }
    } finally {
      _seatSyncRunning = false;
    }
  }

  Widget _defaultAvatar(Size size, String name) {
    return Container(
      width: size.width,
      height: size.height,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            Color(0xFF173B79),
            Color(0xFF8C4BA8),
            Color(0xFFFFC64B),
          ],
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase(),
        style: TextStyle(
          color: Colors.white,
          fontSize: size.width * .42,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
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
        final url = avatars[user.id];

        if (url == null || url.isEmpty) {
          return _defaultAvatar(size, user.name);
        }

        return ClipOval(
          child: SizedBox(
            width: size.width,
            height: size.height,
            child: Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  _defaultAvatar(size, user.name),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSeatBackground(
    BuildContext context,
    Size size,
    ZegoUIKitUser? user,
    Map<String, dynamic> extraInfo,
  ) {
    return Container(
      width: size.width,
      height: size.height,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [
            Color(0xFFFFF1A8),
            Color(0xFFFFC33D),
            Color(0xFF9A5608),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: _gold,
          width: 2.5,
        ),
        boxShadow: [
          BoxShadow(
            color: _gold.withValues(alpha: .45),
            blurRadius: 10,
            spreadRadius: 1,
          ),
        ],
      ),
      alignment: Alignment.center,
      child: user == null
          ? const Icon(
              Icons.chair_alt_rounded,
              color: Color(0xFF75430B),
              size: 31,
            )
          : null,
    );
  }

  Widget _buildSeatForeground(
    BuildContext context,
    Size size,
    ZegoUIKitUser? user,
    Map<String, dynamic> extraInfo,
  ) {
    if (user == null) return const SizedBox.shrink();

    final isLocalHost = user.id == _zegoUserId && _isHost;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (isLocalHost)
          Positioned(
            top: -17,
            left: 0,
            right: 0,
            child: Icon(
              Icons.workspace_premium,
              color: _gold,
              size: 28,
              shadows: [
                Shadow(
                  color: _gold.withValues(alpha: .9),
                  blurRadius: 12,
                ),
              ],
            ),
          ),
        Positioned(
          top: 0,
          right: 0,
          child: Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: const Color(0xFF071735),
              shape: BoxShape.circle,
              border: Border.all(color: _gold, width: 1.2),
            ),
            alignment: Alignment.center,
            child: SizedBox(
              width: 14,
              height: 14,
              child: ZegoMicrophoneStateIcon(targetUser: user),
            ),
          ),
        ),
      ],
    );
  }

  List<ZegoLiveAudioRoomLayoutRowConfig> _makeRows() {
    final rows = <ZegoLiveAudioRoomLayoutRowConfig>[];
    var remaining = _seatCount;

    while (remaining > 0) {
      final inRow = math.min(5, remaining);

      rows.add(
        ZegoLiveAudioRoomLayoutRowConfig(
          count: inRow,
          seatSpacing: 3,
          alignment: ZegoLiveAudioRoomLayoutAlignment.spaceAround,
        ),
      );

      remaining -= inRow;
    }

    return rows;
  }

  Future<void> _requestSeat() async {
    if (_isHost || _seatRequestSent) return;

    final permission = await Permission.microphone.status;

    if (!permission.isGranted) {
      final result = await Permission.microphone.request();

      if (!result.isGranted) {
        _showSnack('Microphone permission is required.');
        return;
      }
    }

    try {
      final result =
          await ZegoUIKitPrebuiltLiveAudioRoomController()
              .seat
              .audience
              .applyToTake();

      if (!mounted) return;

      setState(() => _seatRequestSent = result);

      if (!result) {
        _showSnack('Seat request could not be sent.');
      } else {
        _showSnack('Seat request sent.');
      }
    } catch (e) {
      if (mounted) _showSnack('Seat request error: $e');
    }
  }

  Future<void> _cancelSeatRequest() async {
    try {
      await ZegoUIKitPrebuiltLiveAudioRoomController()
          .seat
          .audience
          .cancelTakingRequest();

      if (!mounted) return;

      setState(() => _seatRequestSent = false);
      _showSnack('Seat request cancelled.');
    } catch (e) {
      if (mounted) _showSnack('Request cancel failed: $e');
    }
  }

  Widget _seatRequestButton() {
    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        foregroundColor: _gold,
        side: const BorderSide(color: _gold),
        backgroundColor: const Color(0xFF101D43),
      ),
      onPressed: _seatRequestSent
          ? _cancelSeatRequest
          : _requestSeat,
      icon: Icon(
        _seatRequestSent ? Icons.close : Icons.event_seat,
      ),
      label: Text(
        _seatRequestSent ? 'Cancel Request' : 'Request Seat',
      ),
    );
  }

  Future<void> _leaveRoom() async {
    if (_leaving || !_roomJoined) return;

    _leaving = true;
    _roomJoined = false;

    try {
      await _supabase.rpc(
        'leave_room_seat',
        params: {'p_room_id': widget.roomId},
      );
    } catch (e) {
      debugPrint('Leave seat error: $e');
    }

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

  void _showSnack(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: _purple,
      ),
    );
  }

  void _showInfo() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF0B1A3A),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(22),
        ),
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
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 14),
              _infoLine('Room', _roomName),
              _infoLine('Room ID', widget.roomId),
              _infoLine('Members', '$_memberCount'),
              _infoLine('Voice seats', '$_seatCount'),
              _infoLine('Role', _isHost ? 'Host' : 'Member'),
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
            width: 100,
            child: Text(
              label,
              style: const TextStyle(color: Colors.white60),
            ),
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

  Widget _profilePill() {
    return Container(
      padding: const EdgeInsets.fromLTRB(5, 4, 12, 4),
      decoration: BoxDecoration(
        color: const Color(0xE6071028),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: _gold.withValues(alpha: .65),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 23,
            backgroundColor: const Color(0xFF37643D),
            backgroundImage: _photoUrl.isNotEmpty
                ? NetworkImage(_photoUrl)
                : null,
            child: _photoUrl.isEmpty
                ? const Icon(Icons.person, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _userName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'ID: ${_publicId.isEmpty ? widget.roomId : _publicId}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _goldRoomBanner() {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 280),
        padding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 9,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFF08152E),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: _gold, width: 2),
          boxShadow: [
            BoxShadow(
              color: _gold.withValues(alpha: .35),
              blurRadius: 13,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.diamond,
              color: _gold,
              size: 18,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                _roomName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFFFE56B),
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.diamond,
              color: _gold,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  Widget _topHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 5, 12, 0),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _profilePill()),
              IconButton(
                onPressed: _showInfo,
                icon: const Icon(
                  Icons.share_outlined,
                  color: Colors.white,
                  size: 29,
                ),
              ),
              IconButton(
                onPressed: _exitRoom,
                icon: const Icon(
                  Icons.power_settings_new,
                  color: Colors.white,
                  size: 31,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Stack(
            alignment: Alignment.center,
            children: [
              _goldRoomBanner(),
              Positioned(
                top: -15,
                child: Icon(
                  Icons.workspace_premium,
                  color: _gold,
                  size: 31,
                  shadows: [
                    Shadow(
                      color: _gold.withValues(alpha: .8),
                      blurRadius: 12,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xDD07152E),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: _gold.withValues(alpha: .7),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.emoji_events,
                      color: _gold,
                      size: 24,
                    ),
                    SizedBox(width: 5),
                    Text(
                      '0',
                      style: TextStyle(
                        color: _gold,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              CircleAvatar(
                radius: 17,
                backgroundColor: const Color(0xFF205B37),
                backgroundImage: _photoUrl.isNotEmpty
                    ? NetworkImage(_photoUrl)
                    : null,
                child: _photoUrl.isEmpty
                    ? const Icon(
                        Icons.person,
                        color: Colors.white,
                        size: 18,
                      )
                    : null,
              ),
              const SizedBox(width: 7),
              Container(
                width: 37,
                height: 37,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF23552C),
                  border: Border.all(color: _gold, width: 1.5),
                ),
                child: const Text(
                  '1',
                  style: TextStyle(
                    color: _gold,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _tabsAndWelcome() {
    const labels = ['All', 'Chat', 'Gifts', 'Notify'];

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 5, 20, 5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: List.generate(labels.length, (i) {
              final selected = _selectedTab == i;

              return GestureDetector(
                onTap: () {
                  setState(() => _selectedTab = i);

                  if (i == 1) {
                    _showSnack('Room chat is not connected yet.');
                  } else if (i == 2) {
                    _showSnack('Gift catalogue is not connected yet.');
                  } else if (i == 3) {
                    _showSnack('Notifications are not connected yet.');
                  }
                },
                child: Padding(
                  padding: const EdgeInsets.only(
                    right: 22,
                    top: 8,
                    bottom: 8,
                  ),
                  child: Column(
                    children: [
                      Text(
                        labels[i],
                        style: TextStyle(
                          color: selected
                              ? const Color(0xFFFFE56B)
                              : Colors.white,
                          fontSize: 17,
                          fontWeight: selected
                              ? FontWeight.bold
                              : FontWeight.w400,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        width: selected ? 25 : 0,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFE56B),
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 11,
            ),
            decoration: BoxDecoration(
              color: const Color(0xE607142E),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: const Color(0xFF263A65),
              ),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.campaign_outlined,
                  color: _gold,
                  size: 25,
                ),
                SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Welcome to Fresh Live. Please respect each other and talk politely.',
                    style: TextStyle(
                      color: Color(0xFFFFF1A5),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sideButton(
    IconData icon,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: Container(
        width: 53,
        height: 53,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xCC0B1B43),
          border: Border.all(
            color: _gold,
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: _gold.withValues(alpha: .3),
              blurRadius: 9,
            ),
          ],
        ),
        child: Icon(icon, color: _gold, size: 29),
      ),
    );
  }

  Widget _sideShortcuts() {
    return Positioned(
      right: 8,
      bottom: 105,
      child: Column(
        children: [
          _sideButton(
            Icons.music_note,
            () => _showSnack('Music player is not connected yet.'),
          ),
          const SizedBox(height: 15),
          _sideButton(
            Icons.directions_car,
            () => _showSnack('Car effects are not connected yet.'),
          ),
          const SizedBox(height: 15),
          _sideButton(
            Icons.sports_esports,
            () => _showSnack('Room games are not connected yet.'),
          ),
        ],
      ),
    );
  }

  Widget _loadingScreen() {
    return const Scaffold(
      backgroundColor: _navy,
      body: Center(
        child: CircularProgressIndicator(color: _gold),
      ),
    );
  }

  Widget _errorScreen() {
    return Scaffold(
      backgroundColor: _navy,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [_navy, _purple, Color(0xFF17133F)],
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
                  Icons.error_outline,
                  color: Colors.redAccent,
                  size: 42,
                ),
                const SizedBox(height: 12),
                Text(
                  _error ?? 'Something went wrong.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () {
                    setState(() {
                      _loading = true;
                      _error = null;
                      _leaving = false;
                      _roomJoined = false;
                      _seatRequestSent = false;
                      _lastSyncedSeatNumber = null;
                      _pendingSeatNumber = null;
                    });
                    _initializeRoom();
                  },
                  child: const Text('RETRY'),
                ),
                TextButton(
                  onPressed: () =>
                      Navigator.of(context).maybePop(),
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
    if (_loading) return _loadingScreen();
    if (_error != null) return _errorScreen();

    final config = _isHost
        ? ZegoUIKitPrebuiltLiveAudioRoomConfig.host()
        : ZegoUIKitPrebuiltLiveAudioRoomConfig.audience();

    config.background = const _FreshRoomBackground();

    config.seat.hostIndexes = [_hostSeatIndex];

    if (_isHost) {
      config.seat.takeIndexWhenJoining = _hostSeatIndex;
    }

    config.seat.closeWhenJoining = false;
    config.seat.showSoundWaveInAudioMode = false;

    config.seat.layout.rowConfigs = _makeRows();
    config.seat.layout.rowSpacing = 20;

    config.seat.avatarBuilder = _buildSeatAvatar;
    config.seat.backgroundBuilder = _buildSeatBackground;
    config.seat.keepOriginalForeground = true;
    config.seat.foregroundBuilder = _buildSeatForeground;

    config.seat.canAutoSwitchOnClicked = (index) => true;

    config.bottomMenuBar.visible = true;
    config.bottomMenuBar.showInRoomMessageButton = true;

    if (!_isHost) {
      config.bottomMenuBar.audienceExtendButtons = [
        _seatRequestButton(),
      ];
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _exitRoom();
      },
      child: Scaffold(
        backgroundColor: _navy,
        body: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  _topHeader(),
                  _tabsAndWelcome(),
                  Expanded(
                    child: ZegoUIKitPrebuiltLiveAudioRoom(
                      appID: _zegoAppId,
                      token: _zegoToken,
                      userID: _zegoUserId,
                      userName: _userName,
                      roomID: widget.roomId,
                      config: config,
                      events:
                          ZegoUIKitPrebuiltLiveAudioRoomEvents(
                        seat: ZegoLiveAudioRoomSeatEvents(
                          onChanged: (
                            takenSeats,
                            untakenSeats,
                          ) {
                            _loadSeatAvatars(takenSeats);

                            _syncLocalSeatToDatabase(
                              Map<int, ZegoUIKitUser>.from(
                                takenSeats,
                              ),
                            );

                            final localIsOnSeat =
                                takenSeats.values.any(
                              (u) => u.id == _zegoUserId,
                            );

                            if (localIsOnSeat &&
                                _seatRequestSent &&
                                mounted) {
                              setState(() {
                                _seatRequestSent = false;
                              });
                            }
                          },
                          audience:
                              ZegoLiveAudioRoomSeatAudienceEvents(
                            onTakingRequestFailed: () {
                              if (mounted) {
                                setState(() {
                                  _seatRequestSent = false;
                                });
                                _showSnack('Seat request failed.');
                              }
                            },
                            onTakingRequestRejected: () {
                              if (mounted) {
                                setState(() {
                                  _seatRequestSent = false;
                                });
                                _showSnack(
                                  'Host rejected the seat request.',
                                );
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              _sideShortcuts(),
            ],
          ),
        ),
      ),
    );
  }
}

class _FreshRoomBackground extends StatelessWidget {
  const _FreshRoomBackground();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _GalaxyPainter(),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF061638),
              Color(0xFF071D4B),
              Color(0xFF11194B),
              Color(0xFF29124C),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
      ),
    );
  }
}

class _GalaxyPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(37);

    final nebulaPaint = Paint()
      ..color = const Color(0x222D5BFF)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 42);

    canvas.drawCircle(
      Offset(size.width * .25, size.height * .77),
      size.width * .24,
      nebulaPaint,
    );

    nebulaPaint.color = const Color(0x334F1B86);

    canvas.drawCircle(
      Offset(size.width * .75, size.height * .86),
      size.width * .27,
      nebulaPaint,
    );

    for (int i = 0; i < 115; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final radius = .6 + random.nextDouble() * 1.4;

      final paint = Paint()
        ..color = Color.lerp(
          const Color(0xFF78C7FF),
          const Color(0xFFFFE6A0),
          random.nextDouble(),
        )!
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          1.2,
        );

      canvas.drawCircle(Offset(x, y), radius, paint);
    }

    for (int i = 0; i < 12; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height;
      final length = 4 + random.nextDouble() * 7;

      final paint = Paint()
        ..color = const Color(0xAA70C7FF)
        ..strokeWidth = 1;

      canvas.drawLine(
        Offset(x - length, y),
        Offset(x + length, y),
        paint,
      );

      canvas.drawLine(
        Offset(x, y - length),
        Offset(x, y + length),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}
