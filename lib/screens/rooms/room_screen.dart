import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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

  int selectedTab = 0;
  List<RoomSeat> roomSeats = [];
  Map<String, dynamic>? myProfile;
  bool loading = true;
  bool busy = false;

  final db = Supabase.instance.client;

  int get totalSeats => [10, 12, 15, 20, 30].contains(widget.seatCount)
      ? widget.seatCount
      : 10;

  @override
  void initState() {
    super.initState();
    loadRoom();
  }

  Future<void> loadRoom() async {
    try {
      final user = db.auth.currentUser;

      if (user != null) {
        myProfile = await db
            .from('profiles')
            .select('display_name, public_id, photo_url')
            .eq('id', user.id)
            .maybeSingle();
      }

      await RoomService.instance.joinRoom(widget.roomId);
      await refreshSeats();
    } catch (e) {
      if (mounted) {
        showMessage(e.toString());
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> refreshSeats() async {
    try {
      final result = await RoomService.instance.getSeats(widget.roomId);
      if (mounted) setState(() => roomSeats = result);
    } catch (e) {
      if (mounted) showMessage(e.toString());
    }
  }

  Future<void> takeSeat(int number) async {
    if (busy) return;

    setState(() => busy = true);

    try {
      await RoomService.instance.takeSeat(
        roomId: widget.roomId,
        seatNumber: number,
      );
      await refreshSeats();
    } catch (e) {
      showMessage(e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> leaveRoom() async {
    try {
      await RoomService.instance.leaveRoom(widget.roomId);
    } catch (e) {
      showMessage(e.toString());
    }

    if (mounted) Navigator.of(context).maybePop();
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Widget avatar(String? url, {double size = 37}) {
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
            url != null && url.isNotEmpty ? NetworkImage(url) : null,
        child: url == null || url.isEmpty
            ? const Icon(Icons.person, color: Colors.white)
            : null,
      ),
    );
  }

  Widget circleButton(IconData icon, VoidCallback action,
      {double size = 39}) {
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
        child: Icon(icon, color: Colors.white, size: size * .55),
      ),
    );
  }

  Widget header() {
    final name =
        myProfile?['display_name']?.toString() ?? 'Fresh Live User';
    final photo = myProfile?['photo_url']?.toString();

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 5),
      child: Row(
        children: [
          avatar(photo, size: 43),
          const SizedBox(width: 7),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: const Color(0xB9001029),
                borderRadius: BorderRadius.circular(25),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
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
          const SizedBox(width: 8),
          circleButton(Icons.refresh, refreshSeats),
          const SizedBox(width: 7),
          circleButton(Icons.power_settings_new, leaveRoom),
        ],
      ),
    );
  }

  Widget counters() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 15),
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
                Icon(Icons.emoji_events, color: gold, size: 22),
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
          avatar(myProfile?['photo_url']?.toString(), size: 29),
          const SizedBox(width: 5),
          Container(
            width: 29,
            height: 29,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF25421D),
              border: Border.all(color: gold, width: 1.5),
            ),
            child: const Text(
              '1',
              style: TextStyle(color: gold, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget seat(int number) {
    final seatData = roomSeats.where((s) => s.seatIndex == number).firstOrNull;
    final occupied = seatData?.isOccupied ?? false;
    final hostSeat = number == 3;

    return InkWell(
      onTap: () {
        if (!occupied && !hostSeat) takeSeat(number);
      },
      borderRadius: BorderRadius.circular(50),
      child: SizedBox(
        height: 75,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: hostSeat ? 72 : 48,
              height: hostSeat ? 72 : 48,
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
                        size: 68,
                      ),
                    )
                  : const Icon(
                      Icons.chair_rounded,
                      color: gold,
                      size: 31,
                    ),
            ),
            const SizedBox(height: 3),
            Text(
              hostSeat ? 'Host' : '$number',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
              ),
            ),
            if (hostSeat)
              const Text(
                '🎁 0',
                style: TextStyle(color: gold, fontSize: 10),
              ),
          ],
        ),
      ),
    );
  }

  Widget seatGrid() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 15, 8, 5),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: totalSeats,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 5,
          mainAxisExtent: 83,
          crossAxisSpacing: 1,
          mainAxisSpacing: 1,
        ),
        itemBuilder: (_, index) => seat(index + 1),
      ),
    );
  }

  Widget tabs() {
    const labels = ['All', 'Chat', 'Gifts', 'Notify'];

    return Row(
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
                    fontSize: 16,
                    fontWeight:
                        active ? FontWeight.bold : FontWeight.normal,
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
    );
  }

  Widget welcome() {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 48, 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xD9000C22),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Text(
        'Welcome to Fresh Live. Please respect each other and talk politely.',
        style: TextStyle(
          color: Color(0xFFFFF2A0),
          fontSize: 12,
        ),
      ),
    );
  }

  Widget sideButton(IconData icon) {
    return Container(
      width: 48,
      height: 48,
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: const Color(0x443A315A),
        shape: BoxShape.circle,
        border: Border.all(color: gold, width: 1.5),
      ),
      child: Icon(icon, color: gold, size: 27),
    );
  }

  Widget bottomButton(IconData icon) {
    return Container(
      width: 42,
      height: 42,
      decoration: const BoxDecoration(
        color: Color(0x663B315A),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: Colors.white, size: 23),
    );
  }

  Widget bottomBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 5, 10, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          bottomButton(Icons.chat_bubble_outline),
          bottomButton(Icons.mic_none),
          bottomButton(Icons.emoji_emotions_outlined),
          Container(
            width: 64,
            height: 64,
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
                  blurRadius: 10,
                ),
              ],
            ),
            child: const Icon(
              Icons.card_giftcard,
              color: gold,
              size: 35,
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
          const Positioned.fill(
            child: CustomPaint(painter: _RoomBackgroundPainter()),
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
                        right: 8,
                        bottom: 20,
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
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);

      canvas.drawCircle(Offset(x, y), radius, paint);
    }

    final cloudPaint = Paint()
      ..color = const Color(0x443E315C)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 35);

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
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
