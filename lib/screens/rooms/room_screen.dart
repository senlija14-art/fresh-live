import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zego_uikit_prebuilt_live_audio_room/zego_uikit_prebuilt_live_audio_room.dart';

import '../../services/room_service.dart';

class RoomScreen extends StatefulWidget {
  const RoomScreen({
    super.key,
    required this.roomId,
    this.roomName = 'Fresh Live',
    this.seatCount = 12,
    this.isHost = false,
  });

  final String roomId;
  final String roomName;
  final int seatCount;
  final bool isHost;

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  static const int _zegoAppId = 169319773;
  static const String _tokenFunctionName = 'super-handler';

  bool _loading = true;
  bool _joinedDatabase = false;
  bool _effectiveIsHost = false;
  bool _leaving = false;

  String? _error;
  String? _token;
  String? _userId;
  String? _userName;

  SupabaseClient get _supabase => Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _prepareRoom();
  }

  Future<void> _prepareRoom() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final user = _supabase.auth.currentUser;
      if (user == null) {
        throw Exception('Please sign in before entering a room.');
      }

      final permission = await Permission.microphone.request();
      if (!permission.isGranted) {
        throw Exception(
          'Microphone permission is required. Enable it in Android Settings.',
        );
      }

      final room = await _supabase
          .from('live_rooms')
          .select('owner_id')
          .eq('room_id', widget.roomId)
          .maybeSingle();

      final ownerId = room?['owner_id']?.toString();
      final isHost = ownerId != null && ownerId == user.id
          ? true
          : widget.isHost;

      final profile = await _supabase
          .from('profiles')
          .select('display_name')
          .eq('user_id', user.id)
          .maybeSingle();

      final rawName = profile?['display_name']?.toString().trim();
      final displayName =
          rawName != null && rawName.isNotEmpty ? rawName : 'Fresh Live User';

      final response = await _supabase.functions.invoke(
        _tokenFunctionName,
        body: <String, dynamic>{
          'room_id': widget.roomId,
          'user_id': user.id,
          'user_name': displayName,
        },
      );

      final data = response.data;
      if (data is! Map) {
        throw Exception('The voice token service returned an invalid response.');
      }

      final token = (data['token'] ?? data['kitToken'] ?? '').toString();
      final returnedAppId = int.tryParse(
        (data['app_id'] ?? data['appID'] ?? _zegoAppId).toString(),
      );

      if (token.isEmpty || !token.startsWith('04')) {
        throw Exception('A valid ZEGOCLOUD token was not returned.');
      }

      if (returnedAppId != _zegoAppId) {
        throw Exception(
          'ZEGOCLOUD App ID mismatch. Check the super-handler function.',
        );
      }

      await RoomService.instance.joinRoom(widget.roomId);
      _joinedDatabase = true;

      if (!mounted) return;
      setState(() {
        _effectiveIsHost = isHost;
        _token = token;
        _userId = user.id;
        _userName = displayName;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  List<ZegoLiveAudioRoomLayoutRowConfig> _buildSeatRows() {
    final allowedCounts = <int>{10, 12, 15, 20, 30};
    final total = allowedCounts.contains(widget.seatCount)
        ? widget.seatCount
        : 12;

    final rows = <ZegoLiveAudioRoomLayoutRowConfig>[
      ZegoLiveAudioRoomLayoutRowConfig(
        count: 1,
        alignment: ZegoLiveAudioRoomLayoutAlignment.center,
      ),
    ];

    var remaining = total - 1;
    while (remaining > 0) {
      final count = remaining >= 4 ? 4 : remaining;
      rows.add(
        ZegoLiveAudioRoomLayoutRowConfig(
          count: count,
          alignment: ZegoLiveAudioRoomLayoutAlignment.spaceAround,
        ),
      );
      remaining -= count;
    }
    return rows;
  }

  ZegoUIKitPrebuiltLiveAudioRoomConfig _buildConfig() {
    final config = _effectiveIsHost
        ? ZegoUIKitPrebuiltLiveAudioRoomConfig.host()
        : ZegoUIKitPrebuiltLiveAudioRoomConfig.audience();

    config.seat.hostIndexes = [0];
    config.seat.layout.rowConfigs = _buildSeatRows();
    config.seat.showSoundWaveInAudioMode = true;

    if (_effectiveIsHost) {
      config.seat.takeIndexWhenJoining = 0;
      config.seat.closeWhenJoining = false;
      config.turnOnMicrophoneWhenJoining = true;
    } else {
      config.turnOnMicrophoneWhenJoining = false;
    }

    config.useSpeakerWhenJoining = true;
    return config;
  }

  Future<void> _leaveRoom() async {
    if (_leaving) return;
    _leaving = true;

    if (_joinedDatabase) {
      try {
        await RoomService.instance.leaveRoom(widget.roomId);
      } catch (_) {}
      _joinedDatabase = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Color(0xFF10091F),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFFFFD45C)),
        ),
      );
    }

    if (_error != null ||
        _token == null ||
        _userId == null ||
        _userName == null) {
      return Scaffold(
        backgroundColor: const Color(0xFF10091F),
        appBar: AppBar(
          backgroundColor: const Color(0xFF10091F),
          foregroundColor: Colors.white,
          title: const Text('Unable to Join Room'),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.error_outline,
                  color: Colors.redAccent,
                  size: 48,
                ),
                const SizedBox(height: 12),
                Text(
                  _error ?? 'Room connection could not be prepared.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _prepareRoom,
                  child: const Text('Try Again'),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Go Back'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        await _leaveRoom();
        if (mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: ZegoUIKitPrebuiltLiveAudioRoom(
            appID: _zegoAppId,
            appSign: '',
            token: _token!,
            userID: _userId!,
            userName: _userName!,
            roomID: widget.roomId,
            config: _buildConfig(),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    if (_joinedDatabase && !_leaving) {
      _leaving = true;
      RoomService.instance.leaveRoom(widget.roomId).catchError((_) {});
      _joinedDatabase = false;
    }
    super.dispose();
  }
}
