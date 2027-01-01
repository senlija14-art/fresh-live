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
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) {
        throw Exception('Please sign in before entering a room.');
      }

      final micPermission = await Permission.microphone.request();
      if (!micPermission.isGranted) {
        throw Exception(
          'Microphone permission is required. Enable it in Android Settings.',
        );
      }

      final profile = await _supabase
          .from('profiles')
          .select('display_name')
          .eq('id', user.id)
          .maybeSingle();

      final displayName =
          (profile?['display_name'] as String?)?.trim().isNotEmpty == true
              ? (profile!['display_name'] as String).trim()
              : 'Fresh Live User';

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
      final returnedAppId =
          int.tryParse((data['app_id'] ?? data['appID'] ?? _zegoAppId).toString());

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
    final total = widget.seatCount.clamp(10, 30);
    final rows = <ZegoLiveAudioRoomLayoutRowConfig>[];
    var remaining = total;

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
    final config = widget.isHost
        ? ZegoUIKitPrebuiltLiveAudioRoomConfig.host()
        : ZegoUIKitPrebuiltLiveAudioRoomConfig.audience();

    config.seat.hostIndexes = [0];
    config.seat.layout.rowConfigs = _buildSeatRows();
    config.seat.showSoundWaveInAudioMode = true;

    if (widget.isHost) {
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
    if (_joinedDatabase) {
      try {
        await RoomService.instance.leaveRoom(widget.roomId);
      } catch (_) {
        // Keep the room UI exit available even if the membership cleanup fails.
      }
      _joinedDatabase = false;
    }
  }

  Future<bool> _handleBack() async {
    await _leaveRoom();
    return true;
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

    if (_error != null || _token == null || _userId == null || _userName == null) {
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
                const Icon(Icons.error_outline, color: Colors.redAccent, size: 48),
                const SizedBox(height: 12),
                Text(
                  _error ?? 'Room connection could not be prepared.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _loading = true;
                      _error = null;
                    });
                    _prepareRoom();
                  },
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
        await _handleBack();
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
    if (_joinedDatabase) {
      RoomService.instance.leaveRoom(widget.roomId).catchError((_) {});
      _joinedDatabase = false;
    }
    super.dispose();
  }
}
