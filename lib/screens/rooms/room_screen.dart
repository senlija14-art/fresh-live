
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zego_uikit_prebuilt_live_audio_room/zego_uikit_prebuilt_live_audio_room.dart';

import '../../core/app_theme.dart';
import '../../services/room_service.dart';

class RoomScreen extends StatefulWidget {
  final String roomId;
  final String roomName;
  final int seatCount;
  final bool isHost;

  const RoomScreen({
    super.key,
    required this.roomId,
    required this.roomName,
    required this.seatCount,
    this.isHost = false,
  });

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  static const int _appId = 169319773;
  static const String _tokenFunctionName = 'super-handler';

  bool _loading = true;
  bool _leaving = false;
  bool _joined = false;

  String? _error;
  String? _token;

  @override
  void initState() {
    super.initState();
    _loadToken();
  }

  Future<void> _loadToken() async {
    if (!mounted) return;

    setState(() {
      _loading = true;
      _error = null;
      _token = null;
    });

    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;

      if (user == null) {
        throw Exception('Please sign in first.');
      }

      if (widget.roomId.trim().isEmpty) {
        throw Exception('Room ID is missing.');
      }

      if (![10, 12, 15, 20, 30].contains(widget.seatCount)) {
        throw Exception('Invalid room seat count.');
      }

      final response = await client.functions.invoke(
        _tokenFunctionName,
        body: {'room_id': widget.roomId.trim()},
      );

      final data = response.data;

      if (data is! Map) {
        throw Exception('Invalid token server response.');
      }

      if (data['error'] != null) {
        throw Exception(data['error'].toString());
      }

      final receivedToken = data['token']?.toString().trim() ?? '';

      if (receivedToken.isEmpty ||
          !receivedToken.startsWith('04')) {
        throw Exception('The ZEGOCLOUD token is invalid.');
      }

      final returnedAppId = int.tryParse(
        data['app_id']?.toString() ?? '',
      );

      if (returnedAppId != _appId) {
        throw Exception('ZEGOCLOUD App ID mismatch.');
      }

      // Register the user in the Supabase room membership system.
      await RoomService.instance.joinRoom(widget.roomId);

      _joined = true;

      if (!mounted) {
        await _safeLeaveDatabase();
        return;
      }

      setState(() {
        _token = receivedToken;
        _loading = false;
        _error = null;
      });
    } on FunctionException catch (e) {
      if (!mounted) return;

      setState(() {
        _error =
            'Token Function error (${e.status}): '
            '${e.details ?? e.reasonPhrase ?? 'Unknown error'}';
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

  Future<void> _safeLeaveDatabase() async {
    if (!_joined) return;

    try {
      await RoomService.instance.leaveRoom(widget.roomId);
    } catch (_) {
      // Keep the room itself untouched.
    } finally {
      _joined = false;
    }
  }

  List<ZegoLiveAudioRoomLayoutRowConfig> _seatRows() {
    final rows = <ZegoLiveAudioRoomLayoutRowConfig>[];
    var remaining = widget.seatCount;

    while (remaining > 0) {
      final count = remaining > 4 ? 4 : remaining;

      rows.add(
        ZegoLiveAudioRoomLayoutRowConfig(
          count: count,
          alignment: ZegoLiveAudioRoomLayoutAlignment.center,
        ),
      );

      remaining -= count;
    }

    return rows;
  }

  Widget _buildRoom() {
    final user = Supabase.instance.client.auth.currentUser!;

    final userName =
        user.userMetadata?['display_name']?.toString() ??
        user.userMetadata?['full_name']?.toString() ??
        user.email ??
        'Fresh Live User';

    final config = widget.isHost
        ? ZegoUIKitPrebuiltLiveAudioRoomConfig.host()
        : ZegoUIKitPrebuiltLiveAudioRoomConfig.audience();

    config.seat.hostIndexes = [0];
    config.seat.layout.rowConfigs = _seatRows();

    if (widget.isHost) {
      config.seat.takeIndexWhenJoining = 0;

      // Allow audience members to take available seats.
      config.seat.closeWhenJoining = false;
    }

    // Keep ZEGOCLOUD's built-in seat and microphone controls.
    // Speaking indicators are displayed around the avatar.
    // No seat movement or size animation is added.

    return ZegoUIKitPrebuiltLiveAudioRoom(
      appID: _appId,
      token: _token!,
      userID: user.id.replaceAll('-', '_'),
      userName: userName,
      roomID: widget.roomId,
      config: config,
    );
  }

  Future<void> _leaveRoom() async {
    if (_leaving) return;

    _leaving = true;

    await _safeLeaveDatabase();

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    if (_joined) {
      unawaited(_safeLeaveDatabase());
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.deepPurple,
      appBar: AppBar(
        backgroundColor: AppColors.deepPurple,
        foregroundColor: AppColors.gold,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: _leaveRoom,
        ),
        title: Text(
          widget.roomName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(
                color: AppColors.gold,
              ),
            )
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: AppColors.gold,
                          size: 48,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white),
                        ),
                        const SizedBox(height: 18),
                        FilledButton(
                          onPressed: _loadToken,
                          child: const Text('TRY AGAIN'),
                        ),
                        TextButton(
                          onPressed: _leaveRoom,
                          child: const Text('LEAVE ROOM'),
                        ),
                      ],
                    ),
                  ),
                )
              : _buildRoom(),
    );
  }
}
