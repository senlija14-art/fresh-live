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
  static const Color deepPurple = Color(0xFF01291D);
  static const Color purple = Color(0xFF08734D);
  static const Color brightPurple = Color(0xFF20B879);
  static const Color paleLavender = Color(0xFFFFFAEF);
  static const Color gold = Color(0xFFE8C36B);
  static const Color paleGold = Color(0xFFFFF0BD);

  final List<LiveRoom> _rooms = [];
  bool _loading = true;
  bool _openingMyRoom = false;
  String? _error;
  String _searchQuery = '';
  int _selectedTop = 1;
  int _selectedCountry = 0;
  bool _showNewRooms = false;

  static const List<String> _countries = [
    'All',
    'Bangladesh',
    'Philippines',
    'Pakistan',
    'India',
  ];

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
    final query = _searchQuery.trim().toLowerCase();
    final result = _rooms.where((room) {
      final queryMatch = query.isEmpty ||
          room.roomName.toLowerCase().contains(query) ||
          room.roomId.toLowerCase().contains(query);
      return queryMatch;
    }).toList();

    if (_showNewRooms) {
      result.sort((a, b) => b.roomId.compareTo(a.roomId));
    } else {
      result.sort((a, b) => b.viewerCount.compareTo(a.viewerCount));
    }
    return result;
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  Future<void> _openSearch() async {
    final controller = TextEditingController(text: _searchQuery);
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: deepPurple,
        title: const Text('রুম খুঁজুন', style: TextStyle(color: paleGold)),
        content: TextField(
          controller: controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: 'রুমের নাম বা ID',
            hintStyle: const TextStyle(color: Colors.white60),
            prefixIcon: const Icon(Icons.search, color: gold),
            enabledBorder: OutlineInputBorder(
              borderSide: const BorderSide(color: brightPurple),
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
            child: const Text('বাতিল'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, controller.text),
            child: const Text('খুঁজুন'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (value != null && mounted) {
      setState(() => _searchQuery = value.trim());
    }
  }

  Future<void> _openCreateRoom() async {
    final roomId = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const CreateRoomScreen()),
    );
    if (!mounted || roomId == null || roomId.trim().isEmpty) return;

    await _loadRooms();
    try {
      final room = await LiveRoomService.instance.getRoom(roomId);
      if (room == null) {
        _message('রুম তৈরি হয়েছে, কিন্তু রুমের তথ্য পাওয়া যায়নি।');
        return;
      }
      await _enterRoom(room, isHost: true);
    } catch (error) {
      _message('রুম খোলা যায়নি: $error');
    }
  }

  Future<void> _openMyRoomOrCreate() async {
    if (_openingMyRoom) return;
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) {
      _message('প্রথমে লগইন করুন।');
      return;
    }

    setState(() => _openingMyRoom = true);
    try {
      final rooms = await LiveRoomService.instance.getLiveRooms();
      final owned = rooms.where((room) => room.ownerId == userId).toList();
      if (owned.isNotEmpty) {
        await _enterRoom(owned.first, isHost: true);
      } else {
        await _openCreateRoom();
      }
    } catch (error) {
      _message('আপনার রুম খোলা যায়নি: $error');
    } finally {
      if (mounted) setState(() => _openingMyRoom = false);
    }
  }

  Future<void> _enterRoom(LiveRoom room, {required bool isHost}) async {
    if (room.roomId.trim().isEmpty) {
      _message('রুম ID পাওয়া যায়নি।');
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
      _message('রুমে প্রবেশ করা যায়নি: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: paleLavender,
      body: SafeArea(
        bottom: false,
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFFF0D0), Color(0xFFFFFAEF), paleLavender],
              stops: [0, 0.22, 0.55],
            ),
          ),
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: RefreshIndicator(
                  color: purple,
                  onRefresh: _loadRooms,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 16),
                    children: [
                      const SizedBox(height: 7),
                      _buildRechargeBanner(),
                      const SizedBox(height: 10),
                      _buildRankCards(),
                      const SizedBox(height: 10),
                      _buildHotNewButtons(),
                      const SizedBox(height: 10),
                      _buildLeaderboard(),
                      const SizedBox(height: 10),
                      _buildCountryFilters(),
                      _buildRoomSection(),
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
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFF3D8), Color(0xFFF4E1B3)],
        ),
        border: Border(bottom: BorderSide(color: gold, width: 1.5)),
      ),
      child: Row(
        children: [
          _headerTab('Mine', _selectedTop == 0, () {
            setState(() => _selectedTop = 0);
          }),
          const SizedBox(width: 22),
          _headerTab('Hot', _selectedTop == 1, () {
            setState(() => _selectedTop = 1);
          }),
          const Spacer(),
          _headerAction(
            icon: Icons.search_rounded,
            tooltip: 'রুম খুঁজুন',
            onTap: _openSearch,
          ),
          const SizedBox(width: 9),
          _headerAction(
            icon: Icons.home_rounded,
            tooltip: 'আমার রুম',
            onTap: _openingMyRoom ? null : _openMyRoomOrCreate,
            loading: _openingMyRoom,
          ),
        ],
      ),
    );
  }

  Widget _headerAction({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onTap,
    bool loading = false,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(30),
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [Color(0xFF159765), deepPurple],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(color: gold, width: 2.2),
            boxShadow: const [
              BoxShadow(color: Color(0x553C2A08), blurRadius: 5, offset: Offset(0, 2)),
            ],
          ),
          child: loading
              ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(strokeWidth: 2, color: paleGold),
                )
              : Icon(icon, color: paleGold, size: 25),
        ),
      ),
    );
  }

  Widget _headerTab(String label, bool selected, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 7),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: selected ? purple : Colors.transparent, width: 3),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? deepPurple : const Color(0xFF765A2B),
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRechargeBanner() {
    return Container(
      height: 145,
      margin: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: gold, width: 3),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3B075B), Color(0xFF9B36A9), Color(0xFF3B075B)],
        ),
        boxShadow: const [
          BoxShadow(color: Color(0x553C2600), blurRadius: 9, offset: Offset(0, 4)),
        ],
      ),
      child: Stack(
        children: [
          const Positioned(left: 13, top: 10, child: Icon(Icons.auto_awesome, color: paleGold, size: 28)),
          const Positioned(right: 13, bottom: 10, child: Icon(Icons.diamond, color: paleGold, size: 34)),
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFFFE5A0), width: 2),
                gradient: const LinearGradient(
                  colors: [Color(0xFF26043D), Color(0xFF6A1C83), Color(0xFF26043D)],
                ),
              ),
              child: const FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'Weekly Star',
                  style: TextStyle(
                    color: Color(0xFFFFE9A0),
                    fontSize: 39,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1,
                    shadows: [
                      Shadow(color: Colors.black, blurRadius: 5, offset: Offset(2, 3)),
                      Shadow(color: Color(0xFFFFD35B), blurRadius: 12),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRankCards() {
    const items = [
      ('Wealth', Icons.workspace_premium_rounded, Color(0xFF07553C), Color(0xFF012D20)),
      ('Charm', Icons.favorite_rounded, Color(0xFFD34D86), Color(0xFF6B1647)),
      ('Room', Icons.meeting_room_rounded, Color(0xFF7131A0), Color(0xFF2A084C)),
    ];
    return SizedBox(
      height: 112,
      child: Row(
        children: List.generate(items.length, (index) {
          final item = items[index];
          return Expanded(
            child: Container(
              margin: EdgeInsets.only(left: index == 0 ? 10 : 4, right: index == 2 ? 10 : 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: gold, width: 2),
                gradient: LinearGradient(colors: [item.$3, item.$4], begin: Alignment.topLeft, end: Alignment.bottomRight),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.18), blurRadius: 5, offset: const Offset(0, 2))],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(item.$2, color: gold, size: 25),
                  Text(item.$1, style: const TextStyle(color: Color(0xFFFFE58A), fontWeight: FontWeight.w900, fontSize: 15)),
                  const SizedBox(height: 5),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: List.generate(3, (i) => CircleAvatar(
                      radius: 13,
                      backgroundColor: [Colors.pink.shade100, gold, Colors.blue.shade100][i],
                      child: Icon(Icons.person, color: deepPurple, size: 17),
                    )),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildHotNewButtons() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        child: Row(
          children: [
            _filterButton('🔥  Hot', !_showNewRooms, () => setState(() => _showNewRooms = false)),
            const SizedBox(width: 12),
            _filterButton('✹  New', _showNewRooms, () => setState(() => _showNewRooms = true)),
          ],
        ),
      ),
    );
  }

  Widget _filterButton(String label, bool selected, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(25),
      child: Container(
        width: 145,
        height: 43,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: gold, width: 2),
          gradient: LinearGradient(colors: selected ? [Color(0xFF159A68), deepPurple] : [Color(0xFF17664C), Color(0xFF063426)]),
        ),
        child: Text(label, style: const TextStyle(color: Color(0xFFFFEBA7), fontWeight: FontWeight.w900, fontSize: 17)),
      ),
    );
  }

  Widget _buildLeaderboard() {
    final top = _visibleRooms.take(3).toList();
    return Container(
      height: 220,
      margin: const EdgeInsets.symmetric(horizontal: 10),
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: gold, width: 3),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0C6848), Color(0xFF033323), Color(0xFF07513A)],
        ),
        boxShadow: [BoxShadow(color: deepPurple.withValues(alpha: 0.25), blurRadius: 8)],
      ),
      child: Column(
        children: [
          const Text('✦  TOP LIVE ROOMS  ✦', style: TextStyle(color: paleGold, fontWeight: FontWeight.w900, fontSize: 16, letterSpacing: 1)),
          const SizedBox(height: 8),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _podiumItem(top.length > 1 ? top[1].roomName : '2', 2, const Color(0xFF9A9AA8), top.length > 1 ? top[1].coverImageUrl : null),
                _podiumItem(top.isNotEmpty ? top[0].roomName : '1', 1, const Color(0xFFFFC83D), top.isNotEmpty ? top[0].coverImageUrl : null),
                _podiumItem(top.length > 2 ? top[2].roomName : '3', 3, const Color(0xFFC77B43), top.length > 2 ? top[2].coverImageUrl : null),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _podiumItem(String name, int rank, Color color, String? imageUrl) {
    final height = rank == 1 ? 104.0 : 82.0;
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          CircleAvatar(
            radius: rank == 1 ? 31 : 26,
            backgroundColor: gold,
            backgroundImage: imageUrl != null && imageUrl.isNotEmpty ? NetworkImage(imageUrl) : null,
            child: imageUrl == null || imageUrl.isEmpty ? const Icon(Icons.person, color: deepPurple, size: 30) : null,
          ),
          const SizedBox(height: 3),
          Container(
            height: height,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              border: Border.all(color: gold, width: 1.5),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('$rank', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 29)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCountryFilters() {
    return SizedBox(
      height: 43,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        scrollDirection: Axis.horizontal,
        itemCount: _countries.length,
        separatorBuilder: (_, __) => const SizedBox(width: 7),
        itemBuilder: (context, index) {
          final selected = _selectedCountry == index;
          return ChoiceChip(
            label: Text(_countries[index]),
            selected: selected,
            onSelected: (_) => setState(() => _selectedCountry = index),
            selectedColor: purple,
            backgroundColor: Colors.white,
            labelStyle: TextStyle(color: selected ? Colors.white : deepPurple, fontWeight: FontWeight.w800),
            side: BorderSide(color: selected ? gold : Colors.white, width: 1.2),
          );
        },
      ),
    );
  }

  Widget _buildRoomSection() {
    if (_loading) {
      return const Padding(padding: EdgeInsets.all(35), child: Center(child: CircularProgressIndicator(color: purple)));
    }
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          Text('রুম লোড করা যায়নি: $_error', textAlign: TextAlign.center, style: const TextStyle(color: deepPurple)),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: _loadRooms, child: const Text('আবার চেষ্টা করুন')),
        ]),
      );
    }

    final rooms = _visibleRooms;
    if (rooms.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(30),
        child: Center(child: Text('এখনো কোনো লাইভ রুম নেই', style: TextStyle(color: deepPurple, fontWeight: FontWeight.w700))),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: rooms.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 9,
          mainAxisSpacing: 9,
          childAspectRatio: 0.78,
        ),
        itemBuilder: (context, index) => _roomCard(rooms[index]),
      ),
    );
  }

  Widget _roomCard(LiveRoom room) {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    final isHost = room.ownerId == userId;
    return InkWell(
      onTap: () => _enterRoom(room, isHost: isHost),
      borderRadius: BorderRadius.circular(15),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: gold, width: 2),
          gradient: const LinearGradient(colors: [deepPurple, Color(0xFF08734D)]),
          boxShadow: [BoxShadow(color: deepPurple.withValues(alpha: 0.18), blurRadius: 5, offset: const Offset(0, 2))],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (room.coverImageUrl != null && room.coverImageUrl!.isNotEmpty)
              Image.network(room.coverImageUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const ColoredBox(color: deepPurple))
            else
              const ColoredBox(color: deepPurple),
            const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Color(0xDD001B12)]))),
            Positioned(
              left: 8,
              top: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(12)),
                child: const Text('● LIVE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 10)),
              ),
            ),
            Positioned(
              right: 7,
              top: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(color: deepPurple.withValues(alpha: 0.82), borderRadius: BorderRadius.circular(12)),
                child: Text('◉ ${room.viewerCount}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 11)),
              ),
            ),
            Positioned(
              left: 8,
              right: 8,
              bottom: 8,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(room.roomName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 14)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(child: Text(room.category, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 10))),
                      const Icon(Icons.arrow_forward_ios_rounded, color: gold, size: 13),
                    ],
                  ),
                ],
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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: const BoxDecoration(gradient: LinearGradient(colors: [deepPurple, purple])),
      child: Row(
        children: [
          const Icon(Icons.graphic_eq_rounded, color: gold),
          const SizedBox(width: 8),
          Expanded(child: Text(widget.miniVoiceRoomName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
          if (widget.onMiniVoiceReturn != null)
            IconButton(onPressed: widget.onMiniVoiceReturn, icon: const Icon(Icons.open_in_full, color: gold)),
          if (widget.onMiniVoiceExit != null)
            IconButton(onPressed: () async => widget.onMiniVoiceExit!.call(), icon: const Icon(Icons.close_rounded, color: Colors.white)),
        ],
      ),
    );
  }
}
