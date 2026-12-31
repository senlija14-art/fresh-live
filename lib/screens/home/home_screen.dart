import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/live_room.dart';
import '../../services/live_room_service.dart';
import '../../services/room_service.dart';
import '../rooms/create_room_screen.dart';
import '../rooms/room_screen.dart';

class HomeScreen extends StatefulWidget {
  final bool miniVoiceMode;
  final String miniVoiceRoomName;
  final VoidCallback? onMiniVoiceReturn;
  final Future<void> Function()? onMiniVoiceExit;

  const HomeScreen({
    super.key,
    this.miniVoiceMode = false,
    this.miniVoiceRoomName = 'Fresh Live',
    this.onMiniVoiceReturn,
    this.onMiniVoiceExit,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const Color deep = Color(0xFF19002F);
  static const Color purple = Color(0xFF65009B);
  static const Color bright = Color(0xFFB72BFF);
  static const Color gold = Color(0xFFFFD66B);
  static const Color red = Color(0xFFD20B42);

  final List<LiveRoom> _rooms = [];
  bool _loading = true;
  bool _creatingRoom = false;
  String? _error;
  String _searchQuery = '';
  String _selectedTab = 'Hot';

  @override
  void initState() {
    super.initState();
    _loadRooms();
  }

  Future<void> _loadRooms() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rooms = await LiveRoomService.instance.getLiveRooms();
      if (!mounted) return;
      setState(() {
        _rooms
          ..clear()
          ..addAll(rooms);
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  List<LiveRoom> get _visibleRooms {
    final query = _searchQuery.toLowerCase().trim();
    final userId = Supabase.instance.client.auth.currentUser?.id;
    final result = _rooms.where((room) {
      final matchesText = query.isEmpty ||
          room.roomName.toLowerCase().contains(query) ||
          room.roomId.toLowerCase().contains(query);
      final matchesMine = _selectedTab != 'Mine' || room.ownerId == userId;
      return matchesText && matchesMine;
    }).toList();

    if (_selectedTab == 'New') {
      result.sort((a, b) => b.roomId.compareTo(a.roomId));
    } else {
      result.sort((a, b) => b.viewerCount.compareTo(a.viewerCount));
    }
    return result;
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: deep,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openSearch() async {
    final controller = TextEditingController(text: _searchQuery);
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: deep,
        title: const Text('Search Rooms', style: TextStyle(color: gold)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'Room name or ID',
            hintStyle: const TextStyle(color: Colors.white60),
            prefixIcon: const Icon(Icons.search, color: gold),
            enabledBorder: OutlineInputBorder(
              borderSide: const BorderSide(color: bright),
              borderRadius: BorderRadius.circular(12),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: const BorderSide(color: gold),
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: purple),
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('Search'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value != null && mounted) {
      setState(() => _searchQuery = value.trim());
    }
  }

  Future<void> _createRoom() async {
    if (_creatingRoom) return;
    setState(() => _creatingRoom = true);
    try {
      final roomId = await Navigator.push<String>(
        context,
        MaterialPageRoute(builder: (_) => const CreateRoomScreen()),
      );
      if (!mounted || roomId == null || roomId.trim().isEmpty) return;
      await _loadRooms();
      final room = await LiveRoomService.instance.getRoom(roomId);
      if (room == null) {
        _toast('Room created, but room details could not be loaded.');
        return;
      }
      await _enterRoom(room, isHost: true);
    } catch (error) {
      _toast('Could not open room: $error');
    } finally {
      if (mounted) setState(() => _creatingRoom = false);
    }
  }

  Future<void> _enterRoom(LiveRoom room, {required bool isHost}) async {
    if (room.roomId.trim().isEmpty) {
      _toast('Room ID not found.');
      return;
    }
    final allowedSeats = [10, 12, 15, 20, 30];
    final seats = allowedSeats.contains(room.seatCount) ? room.seatCount : 12;
    try {
      await RoomService.instance.joinRoom(room.roomId);
      if (!mounted) return;
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => RoomScreen(
            roomId: room.roomId,
            roomName: room.roomName,
            seatCount: seats,
            isHost: isHost,
          ),
        ),
      );
      if (mounted) await _loadRooms();
    } catch (error) {
      _toast('Could not enter room: $error');
    }
  }

  Future<void> _showRanking() async {
    final ranked = List<LiveRoom>.from(_rooms)
      ..sort((a, b) => b.viewerCount.compareTo(a.viewerCount));
    final top = ranked.take(10).toList();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: deep,
        title: const Text('Ranking', style: TextStyle(color: gold)),
        content: SizedBox(
          width: double.maxFinite,
          child: top.isEmpty
              ? const Text('No live rooms available yet.',
                  style: TextStyle(color: Colors.white))
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: top.length,
                  itemBuilder: (context, index) {
                    final room = top[index];
                    return ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        backgroundColor: purple,
                        child: Text('${index + 1}',
                            style: const TextStyle(color: Colors.white)),
                      ),
                      title: Text(room.roomName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Colors.white)),
                      subtitle: Text('${room.viewerCount} viewers',
                          style: const TextStyle(color: gold)),
                      onTap: () {
                        Navigator.pop(dialogContext);
                        _enterRoom(
                          room,
                          isHost: room.ownerId ==
                              Supabase.instance.client.auth.currentUser?.id,
                        );
                      },
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showFeature(String title) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: deep,
        title: Text(title, style: const TextStyle(color: gold)),
        content: Text('$title features will be available here.',
            style: const TextStyle(color: Colors.white)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: deep,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF16002D),
              Color(0xFF3C006F),
              Color(0xFF7100A8),
              Color(0xFF23003D),
            ],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: RefreshIndicator(
                  color: gold,
                  backgroundColor: deep,
                  onRefresh: _loadRooms,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 14),
                    children: [
                      const SizedBox(height: 7),
                      _buildContactBanner(),
                      const SizedBox(height: 9),
                      _buildFeatureCards(),
                      const SizedBox(height: 11),
                      _buildTopRoom(),
                      const SizedBox(height: 9),
                      _buildRoomGrid(),
                    ],
                  ),
                ),
              ),
              if (widget.miniVoiceMode) _buildMiniVoiceBar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 68,
      padding: const EdgeInsets.fromLTRB(12, 5, 10, 5),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF17002C), Color(0xFF4A087C), Color(0xFF210039)],
        ),
        border: Border(
          bottom: BorderSide(color: gold.withValues(alpha: 0.75), width: 1.2),
        ),
        boxShadow: const [BoxShadow(color: Color(0xAA9D19FF), blurRadius: 12)],
      ),
      child: Row(
        children: [
          _headerTab('Hot', Icons.local_fire_department_rounded),
          const SizedBox(width: 12),
          _headerTab('New', Icons.star_rounded),
          const SizedBox(width: 12),
          _headerTab('Mine', Icons.person_rounded),
          const Spacer(),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                  colors: [Color(0xFF8E20D5), Color(0xFF31004F)]),
              border: Border.all(color: gold, width: 1.5),
              boxShadow: const [
                BoxShadow(color: Color(0xAAE58BFF), blurRadius: 8)
              ],
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              tooltip: 'Search',
              onPressed: _openSearch,
              icon: const Icon(Icons.search_rounded,
                  color: Colors.white, size: 22),
            ),
          ),
          const SizedBox(width: 7),
          InkWell(
            onTap: _creatingRoom ? null : _createRoom,
            borderRadius: BorderRadius.circular(24),
            child: Container(
              height: 42,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: const LinearGradient(
                    colors: [Color(0xFF9B28E8), Color(0xFF3B005F)]),
                border: Border.all(color: gold, width: 2.2),
                boxShadow: const [
                  BoxShadow(color: Color(0xFFFFC94A), blurRadius: 8)
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_creatingRoom)
                    const SizedBox(
                      width: 15,
                      height: 15,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: gold),
                    )
                  else
                    const Icon(Icons.add_circle,
                        color: Colors.white, size: 18),
                  const SizedBox(width: 4),
                  const Text(
                    'Create Room',
                    style: TextStyle(
                      color: Color(0xFFFFE8A1),
                      fontSize: 10,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _headerTab(String label, IconData icon) {
    final selected = _selectedTab == label;
    return InkWell(
      onTap: () => setState(() => _selectedTab = label),
      child: SizedBox(
        height: 56,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: selected ? gold : Colors.white70, size: 18),
            const SizedBox(height: 1),
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : Colors.white70,
                fontSize: 13,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 3),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: selected ? 34 : 0,
              height: 3,
              decoration: BoxDecoration(
                color: bright,
                borderRadius: BorderRadius.circular(4),
                boxShadow: const [BoxShadow(color: bright, blurRadius: 5)],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactBanner() {
    return InkWell(
      onTap: () => _showFeature('Contact Us'),
      borderRadius: BorderRadius.circular(17),
      child: Container(
        height: 116,
        margin: const EdgeInsets.symmetric(horizontal: 10),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: gold, width: 2.5),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF270044), Color(0xFF8E0CCB), Color(0xFF3A005C)],
          ),
          boxShadow: const [
            BoxShadow(color: Color(0xAAE35BFF), blurRadius: 10)
          ],
        ),
        child: Stack(
          children: [
            const Positioned(
              left: 10,
              top: 8,
              child: Icon(Icons.auto_awesome,
                  color: Color(0xFFFFF0B5), size: 18),
            ),
            const Positioned(
              right: 12,
              top: 8,
              child: Icon(Icons.star, color: Color(0xFFFFE28B), size: 15),
            ),
            Positioned(
              left: 13,
              top: 20,
              bottom: 12,
              child: Row(
                children: [
                  const Text(
                    'Contact\nUs',
                    style: TextStyle(
                      color: Color(0xFFFFD66B),
                      fontSize: 31,
                      height: 0.95,
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                      shadows: [
                        Shadow(
                            color: Colors.black,
                            blurRadius: 5,
                            offset: Offset(2, 3)),
                        Shadow(color: Color(0xFFFFE6A0), blurRadius: 7),
                      ],
                    ),
                  ),
                  const SizedBox(width: 5),
                  Container(
                    width: 27,
                    height: 27,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: gold, width: 1.5),
                    ),
                    child: const Icon(Icons.arrow_forward,
                        color: gold, size: 17),
                  ),
                ],
              ),
            ),
            Positioned(
              right: 9,
              bottom: 7,
              child: Container(
                width: 112,
                height: 95,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(48),
                  gradient: const RadialGradient(
                    colors: [Color(0xFFFFD77C), Color(0xFF9B32D1)],
                  ),
                  border: Border.all(color: gold, width: 2),
                ),
                child: const Icon(Icons.workspace_premium_rounded,
                    color: Color(0xFFFFF0B5), size: 64),
              ),
            ),
            const Positioned(
              right: 111,
              bottom: 14,
              child: Icon(Icons.auto_awesome,
                  color: Color(0xFFFFD66B), size: 30),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureCards() {
    return SizedBox(
      height: 88,
      child: Row(
        children: [
          _featureCard(
            'Ranking',
            Icons.workspace_premium_rounded,
            const [Color(0xFF9C6819), Color(0xFF3A1600)],
            _showRanking,
          ),
          _featureCard(
            'CP',
            Icons.favorite_rounded,
            const [Color(0xFFE21B9A), Color(0xFF5A064B)],
            () => _showFeature('CP'),
          ),
          _featureCard(
            'Family',
            Icons.shield_rounded,
            const [Color(0xFF168E49), Color(0xFF06381E)],
            () => _showFeature('Family'),
          ),
        ],
      ),
    );
  }

  Widget _featureCard(
      String title, IconData icon, List<Color> colors, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: gold, width: 2),
            gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: colors),
            boxShadow: const [
              BoxShadow(color: Color(0x887A20B5), blurRadius: 6)
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(title,
                  style: const TextStyle(
                      color: Color(0xFFFFEAA2),
                      fontWeight: FontWeight.w900,
                      fontSize: 13)),
              const SizedBox(height: 3),
              Icon(icon, color: gold, size: 39),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopRoom() {
    final topRoom = _visibleRooms.isEmpty ? null : _visibleRooms.first;
    final image = topRoom?.coverImageUrl;
    return Container(
      height: 142,
      margin: const EdgeInsets.symmetric(horizontal: 10),
      padding: const EdgeInsets.fromLTRB(9, 8, 9, 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: gold, width: 2.5),
        gradient: const LinearGradient(
          colors: [Color(0xFF2A0048), Color(0xFF7200A6), Color(0xFF28003F)],
        ),
        boxShadow: const [
          BoxShadow(color: Color(0xAAE35BFF), blurRadius: 8)
        ],
      ),
      child: Column(
        children: [
          const Text(
            '✦  TOP 1 LIVE ROOM  ✦',
            style: TextStyle(
                color: Color(0xFFFFE69A),
                fontSize: 13,
                fontWeight: FontWeight.w900,
                letterSpacing: 1),
          ),
          const SizedBox(height: 5),
          Expanded(
            child: InkWell(
              onTap: topRoom == null
                  ? _showRanking
                  : () => _enterRoom(
                        topRoom,
                        isHost: topRoom.ownerId ==
                            Supabase.instance.client.auth.currentUser?.id,
                      ),
              borderRadius: BorderRadius.circular(12),
              child: Row(
                children: [
                  const SizedBox(width: 5),
                  Container(
                    width: 75,
                    height: 75,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: gold, width: 3),
                      boxShadow: const [
                        BoxShadow(color: Color(0xFFFFD45A), blurRadius: 8)
                      ],
                    ),
                    child: CircleAvatar(
                      backgroundColor: deep,
                      backgroundImage:
                          image != null && image.isNotEmpty
                              ? NetworkImage(image)
                              : null,
                      child: image == null || image.isEmpty
                          ? const Icon(Icons.person, color: gold, size: 39)
                          : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      height: 75,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: gold, width: 2),
                        gradient: const LinearGradient(
                            colors: [Color(0xFFFFD84E), Color(0xFFB51648)]),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('TOP 1',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 25,
                                  fontWeight: FontWeight.w900,
                                  shadows: [
                                    Shadow(
                                        color: Colors.black54, blurRadius: 4)
                                  ])),
                          Text(
                            topRoom?.roomName ?? 'No live room yet',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 11),
                          ),
                          if (topRoom != null)
                            Text('${topRoom.viewerCount} viewers',
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 9)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoomGrid() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(35),
        child: Center(child: CircularProgressIndicator(color: gold)),
      );
    }
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text('Could not load rooms: $_error',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white)),
            const SizedBox(height: 8),
            OutlinedButton(
                onPressed: _loadRooms, child: const Text('Try Again')),
          ],
        ),
      );
    }

    final rooms = _visibleRooms;
    if (rooms.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(28),
        child: Center(
          child: Text('No live rooms available.',
              style: TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w700)),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(9, 0, 9, 4),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: rooms.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 0.83,
        ),
        itemBuilder: (context, index) => _roomCard(rooms[index], index),
      ),
    );
  }

  Widget _roomCard(LiveRoom room, int index) {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    final isHost = room.ownerId == userId;
    final frameColors = [
      const Color(0xFFFFD64F),
      const Color(0xFFB9D9FF),
      const Color(0xFFFF9BC8),
    ];
    return InkWell(
      onTap: () => _enterRoom(room, isHost: isHost),
      borderRadius: BorderRadius.circular(15),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: frameColors[index % 3], width: 2),
          gradient: const LinearGradient(
              colors: [Color(0xFF230039), Color(0xFF6E16A0)]),
          boxShadow: const [
            BoxShadow(color: Color(0x886A0A9D), blurRadius: 6)
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (room.coverImageUrl != null &&
                room.coverImageUrl!.isNotEmpty)
              Image.network(
                room.coverImageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    const ColoredBox(color: deep),
              )
            else
              const ColoredBox(color: deep),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x18000000),
                    Colors.transparent,
                    Color(0xEE21002F)
                  ],
                  stops: [0, 0.48, 1],
                ),
              ),
            ),
            Positioned(
              left: 7,
              top: 7,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: red,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: gold, width: 0.8),
                ),
                child: const Text('● LIVE',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 8)),
              ),
            ),
            Positioned(
              right: 7,
              top: 7,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(12)),
                child: Text('♟ ${room.viewerCount}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 10)),
              ),
            ),
            Positioned(
              left: 7,
              bottom: 7,
              right: 7,
              child: Container(
                padding: const EdgeInsets.fromLTRB(7, 6, 7, 6),
                decoration: BoxDecoration(
                  color: const Color(0xD51B0030),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(
                      color: gold.withValues(alpha: 0.7), width: 0.8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(room.roomName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 11)),
                    const SizedBox(height: 2),
                    Text(
                      room.category.isEmpty ? "Let's chat!" : room.category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 9),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 8,
              top: 33,
              child: Container(
                width: 31,
                height: 35,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(9),
                  gradient: const LinearGradient(
                      colors: [Color(0xFFFFE78A), Color(0xFF9D4A00)]),
                  border: Border.all(color: Colors.white, width: 1),
                  boxShadow: const [
                    BoxShadow(color: Color(0xAAFFD45A), blurRadius: 5)
                  ],
                ),
                child: Text('${index + 1}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 19)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniVoiceBar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: const BoxDecoration(
        color: deep,
        border: Border(top: BorderSide(color: gold, width: 1)),
      ),
      child: Row(
        children: [
          const Icon(Icons.graphic_eq_rounded, color: gold),
          const SizedBox(width: 8),
          Expanded(
            child: Text(widget.miniVoiceRoomName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700)),
          ),
          if (widget.onMiniVoiceReturn != null)
            IconButton(
                onPressed: widget.onMiniVoiceReturn,
                icon: const Icon(Icons.open_in_full, color: gold)),
          if (widget.onMiniVoiceExit != null)
            IconButton(
                onPressed: () async => widget.onMiniVoiceExit!.call(),
                icon: const Icon(Icons.close_rounded, color: Colors.white)),
        ],
      ),
    );
  }
}
