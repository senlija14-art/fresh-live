
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:zego_uikit_prebuilt_live_audio_room/zego_uikit_prebuilt_live_audio_room.dart';

import '../../services/room_service.dart';
import '../../models/room_seat.dart';

class RoomScreen extends StatefulWidget {
  final String roomId;
  final String roomName;
  final int seatCount;
  final bool isHost;

  const RoomScreen({
    super.key,
    required this.roomId,
    this.roomName = 'Fresh Live Room',
    this.seatCount = 10,
    this.isHost = false,
  });

  @override
  State<RoomScreen> createState() => _RoomScreenState();
}

class _RoomScreenState extends State<RoomScreen> {
  static const gold = Color(0xFFFFD75B);
  static const navy = Color(0xFF172A49);

  final db = Supabase.instance.client;

  int selectedTab = 0;
  List<RoomSeat> roomSeats = [];
  Map<String, dynamic>? myProfile;

  bool loading = true;
  bool busy = false;
  bool _zegoReady = false;
  bool _zegoConnected = false;
  bool _hasSeat = false;
  bool _micPermissionGranted = false;

  bool _microphoneOn = false;

  String? _zegoToken;
  String? _zegoUserId;
  String? _zegoUserName;

  int get totalSeats =>
      [10, 12, 15, 20, 30].contains(widget.seatCount)
          ? widget.seatCount
          : 10;

  final ZegoUIKitPrebuiltLiveAudioRoomController _zegoController =
      ZegoUIKitPrebuiltLiveAudioRoomController();

  @override
  void initState() {
    super.initState();
    loadRoom();
  }

  @override
  void dispose() {
    try {
      _zegoController.audioVideo.microphone.turnOn(false);
    } catch (_) {}
    super.dispose();
  }

  String _safeZegoId(String value) {
    final cleaned =
        value.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_');

    return cleaned.isEmpty ? 'fresh_live_user' : cleaned;
  }

  Future<bool> _requestMicrophonePermission() async {
    final status = await Permission.microphone.request();
    _micPermissionGranted = status.isGranted;
    return _micPermissionGranted;
  }

  Future<void> loadRoom() async {
    try {
      final user = db.auth.currentUser;

      if (user == null) {
        throw Exception('Please sign in first.');
      }

      myProfile = await db
          .from('profiles')
          .select('display_name, public_id, photo_url')
          .eq('id', user.id)
          .maybeSingle();

      await RoomService.instance.joinRoom(widget.roomId);
      await refreshSeats();

      await _connectZego();
    } catch (e) {
      if (mounted) showMessage(e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> refreshSeats() async {
    try {
      final result =
          await RoomService.instance.getSeats(widget.roomId);

      final currentUserId = db.auth.currentUser?.id;

      if (!mounted) return;

      setState(() {
        roomSeats = result;
        _hasSeat = widget.isHost ||
            result.any((seat) => seat.userId == currentUserId);
      });
    } catch (e) {
      if (mounted) showMessage(e.toString());
    }
  }

  Future<void> _connectZego() async {
    final user = db.auth.currentUser;

    if (user == null) {
      throw Exception('Please sign in first.');
    }

    // The token function also replaces UUID hyphens with underscores.
    _zegoUserId = _safeZegoId(user.id);

    final displayName =
        myProfile?['display_name']?.toString().trim();

    _zegoUserName =
        (displayName == null || displayName.isEmpty)
            ? 'Fresh Live User'
            : displayName;

    // Ask the host for microphone permission before joining.
    // Audience members are asked when they tap an empty seat.
    if (widget.isHost) {
      await _requestMicrophonePermission();
    }

    final response = await db.functions.invoke(
      'zego-room-token',
      body: {'room_id': widget.roomId},
    );

    if (response.data is! Map) {
      throw Exception('Invalid ZEGOCLOUD token response.');
    }

    final tokenData =
        Map<String, dynamic>.from(response.data as Map);

    final token = tokenData['token']?.toString();
    final tokenUserId = tokenData['user_id']?.toString();
    final appId = (tokenData['app_id'] as num?)?.toInt();

    if (token == null || token.isEmpty) {
      throw Exception('ZEGOCLOUD token is missing.');
    }

    if (tokenUserId != _zegoUserId) {
      throw Exception('ZEGOCLOUD user ID does not match.');
    }

    if (appId != 169319773) {
      throw Exception('ZEGOCLOUD App ID does not match.');
    }

    final config = widget.isHost
        ? ZegoUIKitPrebuiltLiveAudioRoomConfig.host()
        : ZegoUIKitPrebuiltLiveAudioRoomConfig.audience();

    config.turnOnMicrophoneWhenJoining =
        widget.isHost && _micPermissionGranted;

    config.useSpeakerWhenJoining = true;

    config.userAvatarUrl =
        myProfile?['photo_url']?.toString();

    // Host occupies the third visual seat (index 2).
    config.seat.hostIndexes = [2];
    config.seat.closeWhenJoining = false;
    config.seat.takeIndexWhenJoining =
        widget.isHost ? 2 : -1;

    // ZEGOCLOUD allows a maximum of four seats per row.
    // The custom screen keeps its original five-column design.
    final rows = <ZegoLiveAudioRoomLayoutRowConfig>[];
    int remaining = totalSeats;

    while (remaining > 0) {
      final count = math.min(4, remaining);
      rows.add(
        ZegoLiveAudioRoomLayoutRowConfig(count: count),
      );
      remaining -= count;
    }

    config.seat.layout =
        ZegoLiveAudioRoomLayoutConfig(rowConfigs: rows);

    if (!mounted) return;

    setState(() {
      _zegoToken = token;
      _zegoReady = true;
    });

    // Allow the Zego widget to initialize and join the room.
    await Future<void>.delayed(
      const Duration(seconds: 2),
    );

    if (!mounted) return;

    setState(() => _zegoConnected = true);

    // Host microphone is enabled automatically when permission exists.
    if (widget.isHost && _micPermissionGranted) {
      _zegoController.audioVideo.microphone.turnOn(true);
      _microphoneOn = true;
    }
  }

  Future<void> takeSeat(int number) async {
    if (busy) return;

    if (!_zegoConnected) {
      showMessage('Voice connection is not ready yet.');
      return;
    }

    if (widget.isHost) return;

    setState(() => busy = true);

    try {
      final permissionGranted =
          await _requestMicrophonePermission();

      if (!permissionGranted) {
        throw Exception(
          'Microphone permission is required to speak.',
        );
      }

      // First reserve the matching Supabase seat.
      await RoomService.instance.takeSeat(
        roomId: widget.roomId,
        seatNumber: number,
      );

      // Supabase seat number starts at 1.
      // ZEGOCLOUD seat index starts at 0.
      final zegoSeatTaken =
          await _zegoController.seat.audience.take(number - 1);

      if (!zegoSeatTaken) {
        await RoomService.instance.leaveSeat(widget.roomId);
        throw Exception(
          'Could not connect your voice seat. Please try again.',
        );
      }

      // Automatically turn on the microphone after taking the seat.
      _zegoController.audioVideo.microphone.turnOn(true);
      _microphoneOn = true;

      _hasSeat = true;
      await refreshSeats();
    } catch (e) {
      if (mounted) {
        showMessage(
          e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _toggleMicrophone() async {
    if (!_zegoConnected) {
      showMessage('Voice connection is not ready yet.');
      return;
    }

    if (!_hasSeat) {
      showMessage('Take a seat before using the microphone.');
      return;
    }

    if (!_micPermissionGranted) {
      final granted = await _requestMicrophonePermission();

      if (!granted) {
        showMessage('Microphone permission is required.');
        return;
      }
    }

    _microphoneOn = !_microphoneOn;

    _zegoController.audioVideo.microphone.turnOn(
      _microphoneOn,
    );

    if (mounted) setState(() {});
  }

  Future<void> leaveRoom() async {
    if (busy) return;

    setState(() => busy = true);

    try {
      if (_zegoConnected) {
        _zegoController.audioVideo.microphone.turnOn(false);
      }

      await RoomService.instance.leaveRoom(widget.roomId);

      if (mounted) {
        Navigator.of(context).maybePop();
      }
    } catch (e) {
      if (mounted) showMessage(e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  RoomSeat? getSeat(int number) {
    for (final seat in roomSeats) {
      if (seat.seatIndex == number) return seat;
    }
    return null;
  }

  Widget avatar(String? url, {double size = 38}) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: gold, width: 1.5),
      ),
      child: CircleAvatar(
        backgroundColor: const Color(0xFF67445A),
        backgroundImage:
            url != null && url.isNotEmpty
                ? NetworkImage(url)
                : null,
        child: url == null || url.isEmpty
            ? const Icon(Icons.person, color: Colors.white)
            : null,
      ),
    );
  }

  Widget circleButton(
    IconData icon,
    VoidCallback action, {
    double size = 38,
  }) {
    return InkWell(
      onTap: action,
      borderRadius: BorderRadius.circular(50),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: const Color(0x66313A59),
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFF8D91A6)),
        ),
        child: Icon(
          icon,
          color: Colors.white,
          size: size * .55,
        ),
      ),
    );
  }

  Widget header() {
    final photo = myProfile?['photo_url']?.toString();

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 5),
      child: Row(
        children: [
          avatar(photo, size: 42),
          const SizedBox(width: 7),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 7,
              ),
              decoration: BoxDecoration(
                color: const Color(0xB9001029),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(
                  color: gold.withValues(alpha: .45),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.roomName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    'ID: ${widget.roomId}',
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
          ),
          const SizedBox(width: 7),
          circleButton(Icons.refresh, refreshSeats),
          const SizedBox(width: 6),
          circleButton(Icons.power_settings_new, leaveRoom),
        ],
      ),
    );
  }

  Widget counters() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 9,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: const Color(0xAA08152D),
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Row(
              children: [
                Icon(Icons.emoji_events, color: gold, size: 21),
                SizedBox(width: 4),
                Text(
                  '0',
                  style: TextStyle(
                    color: gold,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          avatar(
            myProfile?['photo_url']?.toString(),
            size: 29,
          ),
          const SizedBox(width: 5),
          Container(
            width: 29,
            height: 29,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF25421D),
              border: Border.all(color: gold, width: 1.3),
            ),
            child: const Text(
              '1',
              style: TextStyle(
                color: gold,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget seat(int number) {
    final seatData = getSeat(number);
    final occupied = seatData?.isOccupied ?? false;
    final hostSeat = widget.isHost && number == 3;

    return InkWell(
      onTap: () {
        if (!occupied && !hostSeat) {
          takeSeat(number);
        }
      },
      borderRadius: BorderRadius.circular(50),
      child: SizedBox(
        height: 83,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 47,
              height: 47,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0x223B315B),
                border: Border.all(
                  color: gold.withValues(alpha: .85),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: gold.withValues(alpha: .17),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: hostSeat
                  ? ClipOval(
                      child: avatar(
                        myProfile?['photo_url']?.toString(),
                        size: 44,
                      ),
                    )
                  : occupied
                      ? const Icon(
                          Icons.person,
                          color: Colors.white,
                          size: 27,
                        )
                      : const Icon(
                          Icons.chair_rounded,
                          color: gold,
                          size: 29,
                        ),
            ),
            const SizedBox(height: 3),
            Text(
              hostSeat
                  ? 'Host'
                  : (occupied ? 'Occupied' : '$number'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
              ),
            ),
            if (hostSeat)
              const Text(
                '🎁 0',
                style: TextStyle(
                  color: gold,
                  fontSize: 9,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget seatGrid() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(7, 13, 7, 8),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: totalSeats,
        gridDelegate:
            const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 5,
          mainAxisExtent: 83,
          crossAxisSpacing: 1,
          mainAxisSpacing: 3,
        ),
        itemBuilder: (_, index) => seat(index + 1),
      ),
    );
  }

  Widget tabs() {
    const labels = ['All', 'Chat', 'Gifts', 'Notify'];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: const EdgeInsets.only(top: 7),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: Color(0x448D91A6)),
        ),
      ),
      child: Row(
        children: List.generate(labels.length, (index) {
          final active = selectedTab == index;

          return Expanded(
            child: InkWell(
              onTap: () => setState(() => selectedTab = index),
              child: Column(
                children: [
                  Text(
                    labels[index],
                    style: TextStyle(
                      color: active ? gold : Colors.white,
                      fontSize: 14,
                      fontWeight: active
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Container(
                    width: active ? 24 : 0,
                    height: 3,
                    decoration: BoxDecoration(
                      color: gold,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget welcome() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 12, 54, 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xD9000C22),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: gold.withValues(alpha: .25),
        ),
      ),
      child: const Text(
        'Welcome to Fresh Live. Please respect each other and talk politely.',
        style: TextStyle(
          color: Color(0xFFFFF2A0),
          fontSize: 11,
        ),
      ),
    );
  }

  Widget sideButton(IconData icon) {
    return Container(
      width: 43,
      height: 43,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0x443A315A),
        shape: BoxShape.circle,
        border: Border.all(color: gold, width: 1.3),
      ),
      child: Icon(icon, color: gold, size: 24),
    );
  }

  Widget bottomButton(
    IconData icon, {
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(50),
      child: Container(
        width: 39,
        height: 39,
        decoration: const BoxDecoration(
          color: Color(0x663B315A),
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          color: Colors.white,
          size: 21,
        ),
      ),
    );
  }

  Widget bottomBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 5, 8, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          bottomButton(Icons.chat_bubble_outline),
          bottomButton(
            _microphoneOn ? Icons.mic : Icons.mic_off,
            onTap: _toggleMicrophone,
          ),
          bottomButton(Icons.emoji_emotions_outlined),
          Container(
            width: 59,
            height: 59,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(
                colors: [
                  Color(0xFF397A24),
                  Color(0xFF142D21),
                  Color(0xFF30244B),
                ],
              ),
              border: Border.all(color: gold, width: 2),
              boxShadow: [
                BoxShadow(
                  color: gold.withValues(alpha: .35),
                  blurRadius: 9,
                ),
              ],
            ),
            child: const Icon(
              Icons.card_giftcard,
              color: gold,
              size: 32,
            ),
          ),
          bottomButton(Icons.volume_up),
          bottomButton(Icons.mail_outline),
          bottomButton(Icons.grid_view_rounded),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: navy,
      body: Stack(
        children: [
          // The ZEGOCLOUD widget runs behind the existing custom UI.
          // Its visual layer is hidden; the custom Room Screen stays visible.
          if (_zegoReady && _zegoToken != null && _zegoUserId != null)
            Positioned.fill(
              child: IgnorePointer(
                child: ExcludeSemantics(
                  child: Opacity(
                    opacity: 0.001,
                    child: ZegoUIKitPrebuiltLiveAudioRoom(
                      appID: 169319773,
                      token: _zegoToken!,
                      userID: _zegoUserId!,
                      userName: _zegoUserName!,
                      roomID: widget.roomId,
                      config: _buildZegoConfig(),
                    ),
                  ),
                ),
              ),
            ),

          const Positioned.fill(
            child: CustomPaint(
              painter: _RoomBackgroundPainter(),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                header(),
                counters(),
                Expanded(
                  child: Stack(
                    children: [
                      SingleChildScrollView(
                        child: Column(
                          children: [
                            seatGrid(),
                            tabs(),
                            welcome(),
                          ],
                        ),
                      ),
                      Positioned(
                        right: 7,
                        bottom: 15,
                        child: Column(
                          children: [
                            sideButton(Icons.music_note),
                            sideButton(Icons.directions_car),
                            sideButton(Icons.sports_esports),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                bottomBar(),
              ],
            ),
          ),
          if (loading || busy)
            const Positioned.fill(
              child: ColoredBox(
                color: Color(0x55000000),
                child: Center(
                  child: CircularProgressIndicator(color: gold),
                ),
              ),
            ),
        ],
      ),
    );
  }

  ZegoUIKitPrebuiltLiveAudioRoomConfig _buildZegoConfig() {
    final config = widget.isHost
        ? ZegoUIKitPrebuiltLiveAudioRoomConfig.host()
        : ZegoUIKitPrebuiltLiveAudioRoomConfig.audience();

    config.turnOnMicrophoneWhenJoining =
        widget.isHost && _micPermissionGranted;
    config.useSpeakerWhenJoining = true;
    config.userAvatarUrl =
        myProfile?['photo_url']?.toString();

    config.seat.hostIndexes = [2];
    config.seat.closeWhenJoining = false;
    config.seat.takeIndexWhenJoining =
        widget.isHost ? 2 : -1;

    final rows = <ZegoLiveAudioRoomLayoutRowConfig>[];
    int remaining = totalSeats;

    while (remaining > 0) {
      final count = math.min(4, remaining);
      rows.add(
        ZegoLiveAudioRoomLayoutRowConfig(count: count),
      );
      remaining -= count;
    }

    config.seat.layout =
        ZegoLiveAudioRoomLayoutConfig(rowConfigs: rows);

    return config;
  }
}

class _RoomBackgroundPainter extends CustomPainter {
  const _RoomBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    final background = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0xFF172B49),
          Color(0xFF202B49),
          Color(0xFF3D3156),
          Color(0xFF6A4B72),
        ],
        stops: [0, .48, .78, 1],
      ).createShader(rect);

    canvas.drawRect(rect, background);

    final random = math.Random(31);

    for (int i = 0; i < 115; i++) {
      final x = random.nextDouble() * size.width;
      final y = random.nextDouble() * size.height * .75;
      final radius = .5 + random.nextDouble() * 2.2;

      final paint = Paint()
        ..color = Colors.lightBlueAccent.withValues(
          alpha: .12 + random.nextDouble() * .35,
        )
        ..maskFilter = const MaskFilter.blur(
          BlurStyle.normal,
          2,
        );

      canvas.drawCircle(Offset(x, y), radius, paint);
    }

    final cloudPaint = Paint()
      ..color = const Color(0x443E315C)
      ..maskFilter = const MaskFilter.blur(
        BlurStyle.normal,
        35,
      );

    canvas.drawCircle(
      Offset(size.width * .25, size.height * .78),
      size.width * .25,
      cloudPaint,
    );

    canvas.drawCircle(
      Offset(size.width * .75, size.height * .88),
      size.width * .32,
      cloudPaint,
    );
  }

  @override
  bool shouldRepaint(
    covariant CustomPainter oldDelegate,
  ) =>
      false;
}
