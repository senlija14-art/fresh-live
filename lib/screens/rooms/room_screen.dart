
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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
  static const String _tokenFunctionName = 'super-handler';

  final SupabaseClient _supabase = Supabase.instance.client;

  bool _loading = true;
  bool _leaving = false;
  String? _error;

  String _userName = 'Fresh Live User';
  String _zegoToken = '';
  bool _isHost = false;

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
        throw Exception(
          'Microphone permission is required to speak in the room.',
        );
      }

      final profile = await _supabase
          .from('profiles')
          .select('display_name')
          .eq('id', user.id)
          .maybeSingle();

      final displayName =
          profile?['display_name']?.toString().trim() ?? '';

      _userName = displayName.isNotEmpty
          ? displayName
          : 'Fresh Live User';

      final room = await _supabase
          .from('live_rooms')
          .select('owner_id')
          .eq('room_id', widget.roomId)
          .maybeSingle();

      if (room == null) {
        throw Exception('Room not found.');
      }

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

      final returnedAppId = int.tryParse(
        data['app_id']?.toString() ??
            data['appId']?.toString() ??
            '',
      );

      if (returnedAppId != null &&
          returnedAppId != _zegoAppId) {
        throw Exception('ZEGOCLOUD App ID does not match.');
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

      await _supabase.rpc(
        'join_live_room',
        params: {
          'p_room_id': widget.roomId,
        },
      );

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

  List<ZegoLiveAudioRoomLayoutRowConfig> _makeRows() {
    const allowedSeats = [10, 12, 15, 20, 30];

    final count = allowedSeats.contains(widget.seatCount)
        ? widget.seatCount
        : 12;

    final rows = <ZegoLiveAudioRoomLayoutRowConfig>[];
    var remaining = count;

    while (remaining > 0) {
      final rowCount = remaining >= 4 ? 4 : remaining;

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
    if (_leaving) return;

    _leaving = true;

    try {
      await _supabase.rpc(
        'leave_live_room',
        params: {
          'p_room_id': widget.roomId,
        },
      );
    } catch (e) {
      debugPrint('Leave room error: $e');
    }
  }

  @override
  void dispose() {
    _leaveRoom();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Color(0xFF160B2C),
        body: Center(
          child: CircularProgressIndicator(
            color: Color(0xFFFFD45C),
          ),
        ),
      );
    }

    if (_error != null) {
      return Scaffold(
        backgroundColor: const Color(0xFF160B2C),
        body: Center(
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
                  _error!,
                  style: const TextStyle(color: Colors.white),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _loading = true;
                      _error = null;
                    });
                    _initializeRoom();
                  },
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final config = _isHost
        ? ZegoUIKitPrebuiltLiveAudioRoomConfig.host()
        : ZegoUIKitPrebuiltLiveAudioRoomConfig.audience();

    config.seat.hostIndexes = [0];

    // Keep seats open so users can take empty seats directly.
    config.seat.closeWhenJoining = false;

    // Keep the seat positions stable.
    config.seat.showSoundWaveInAudioMode = false;
    config.seat.layout.rowConfigs = _makeRows();
    config.seat.layout.rowSpacing = 18;

    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          _leaveRoom();
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF160B2C),
        body: SafeArea(
          child: ZegoUIKitPrebuiltLiveAudioRoom(
            appID: _zegoAppId,
            token: _zegoToken,
            userID: _supabase.auth.currentUser!.id,
            userName: _userName,
            roomID: widget.roomId,
            config: config,
          ),
        ),
      ),
    );
  }
}
