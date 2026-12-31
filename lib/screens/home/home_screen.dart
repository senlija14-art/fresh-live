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
  static const Color deepPurple = Color(0xFF210033);
  static const Color purple = Color(0xFF7B16B8);
  static const Color brightPurple = Color(0xFFE7A2FF);
  static const Color paleLavender = Color(0xFF3A075B);
  static const Color gold = Color(0xFFFFD45C);
  static const Color redButton = Color(0xFFE0003B);
  static const Color redDark = Color(0xFF78001F);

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
    final userId = Supabase.instance.client.auth.currentUser?.id;
    final result = _rooms.where((room) {
      final queryMatch = query.isEmpty ||
          room.roomName.toLowerCase().contains(query) ||
          room.roomId.toLowerCase().contains(query);
      final mineMatch = _selectedTop != 0 || room.ownerId == userId;
      final country = _countries[_selectedCountry].toLowerCase();
      final countryText = '${room.roomName} ${room.category}'.toLowerCase();
      final countryMatch = _selectedCountry == 0 || countryText.contains(country);
      return queryMatch && mineMatch && countryMatch;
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

  Future<void> _showRoomRanking(String title) async {
    final ranked = List<LiveRoom>.from(_rooms)
      ..sort((a, b) => b.viewerCount.compareTo(a.viewerCount));
    final top = ranked.take(10).toList();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: deepPurple,
        title: Text(title, style: const TextStyle(color: gold, fontWeight: FontWeight.w900)),
        content: SizedBox(
          width: double.maxFinite,
          child: top.isEmpty
              ? const Text('এখনো কোনো লাইভ রুম পাওয়া যায়নি।', style: TextStyle(color: Colors.white))
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: top.length,
                  itemBuilder: (context, index) {
                    final room = top[index];
                    return ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        backgroundColor: purple,
                        child: Text('${index + 1}', style: const TextStyle(color: Colors.white)),
                      ),
                      title: Text(room.roomName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white)),
                      subtitle: Text('${room.viewerCount} viewers', style: const TextStyle(color: gold)),
                      onTap: () {
                        Navigator.pop(dialogContext);
                        _enterRoom(room, isHost: room.ownerId == Supabase.instance.client.auth.currentUser?.id);
                      },
                    );
                  },
                ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('বন্ধ করুন')),
        ],
      ),
    );
  }

  Future<void> _openSearch() async {
    final controller = TextEditingController(text: _searchQuery);
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: deepPurple,
        title: const Text('রুম খুঁজুন', style: TextStyle(color: Colors.white)),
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
              colors: [Color(0xFF210033), Color(0xFF650A91), Color(0xFF26003D)],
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
                      const SizedBox(height: 4),
                      _buildRechargeBanner(),
                      const SizedBox(height: 5),
                      _buildRankCards(),
                      const SizedBox(height: 5),
                      _buildHotNewButtons(),
                      const SizedBox(height: 5),
                      _buildLeaderboard(),
                      const SizedBox(height: 5),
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
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [deepPurple, Color(0xFF6B2B9C), Color(0xFF8E48C5)],
        ),
      ),
      child: Row(
        children: [
          _headerTab('Mine', _selectedTop == 0, () {
            setState(() { _selectedTop = 0; _showNewRooms = false; });
          }),
          const SizedBox(width: 13),
          _headerTab('Hot', _selectedTop == 1, () {
            setState(() => _selectedTop = 1);
          }),
          const Spacer(),
          IconButton(
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 36, height: 36),
            tooltip: 'আমার রুম',
            onPressed: _openingMyRoom ? null : _openMyRoomOrCreate,
            icon: _openingMyRoom
                ? const SizedBox(
                    width: 19,
                    height: 19,
                    child: CircularProgressIndicator(strokeWidth: 2, color: gold),
                  )
                : const Icon(Icons.home_rounded, color: gold, size: 28),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 36, height: 36),
            tooltip: 'Search',
            onPressed: _openSearch,
            icon: Container(
              width: 29,
              height: 29,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(colors: [Color(0xFFFF315B), redDark]),
                border: Border.all(color: gold, width: 1.2),
              ),
              child: const Icon(Icons.search_rounded, color: Colors.white, size: 17),
            ),
          ),
        ],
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
              bottom: BorderSide(color: selected ? gold : Colors.transparent, width: 3),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? const Color(0xFFFFF0A8) : Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRechargeBanner() {
    return InkWell(
      onTap: () => _showRoomRanking('Weekly Star'),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 90,
        margin: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: gold, width: 2),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF4B006F), Color(0xFFB000D9), Color(0xFF36004F)],
          ),
          boxShadow: const [BoxShadow(color: Color(0x886B00A8), blurRadius: 12, spreadRadius: 1)],
        ),
        child: Stack(
          children: [
            const Positioned(left: 13, top: 10, child: Icon(Icons.auto_awesome, color: gold, size: 22)),
            const Positioned(right: 13, bottom: 9, child: Icon(Icons.diamond, color: gold, size: 27)),
            const Center(
              child: Text(
                'Weekly Star',
                style: TextStyle(
                  color: Color(0xFFFFE9A0),
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                  shadows: [Shadow(color: Colors.black87, blurRadius: 6, offset: Offset(1, 2))],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRankCards() {
    const items = [
      ('Wealth', Icons.workspace_premium_rounded, Color(0xFF64108C), Color(0xFF26003D)),
      ('Charm', Icons.favorite_rounded, Color(0xFFB20A83), Color(0xFF510044)),
      ('Room', Icons.meeting_room_rounded, Color(0xFF8C25C7), Color(0xFF300052)),
    ];
    return SizedBox(
      height: 72,
      child: Row(
        children: List.generate(items.length, (index) {
          final item = items[index];
          return Expanded(
            child: Container(
              margin: EdgeInsets.only(left: index == 0 ? 8 : 3, right: index == 2 ? 8 : 3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: gold, width: 1.5),
                gradient: LinearGradient(colors: [item.$3, item.$4]),
                boxShadow: const [BoxShadow(color: Color(0x66500070), blurRadius: 5, offset: Offset(0, 2))],
              ),
              child: InkWell(
                onTap: () => _showRoomRanking(item.$1),
                borderRadius: BorderRadius.circular(11),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(item.$2, color: gold, size: 17),
                    Text(item.$1, style: const TextStyle(color: Color(0xFFFFE58A), fontWeight: FontWeight.w900, fontSize: 12)),
                    const SizedBox(height: 3),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(3, (i) => CircleAvatar(
                        radius: 8,
                        backgroundColor: [Colors.pink.shade100, gold, Colors.blue.shade100][i],
                        child: Icon(Icons.person, color: deepPurple, size: 10),
                      )),
                    ),
                  ],
                ),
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
            _filterButton('🔥 Hot', !_showNewRooms, () => setState(() => _showNewRooms = false)),
            const SizedBox(width: 12),
            _filterButton('⭐ New', _showNewRooms, () => setState(() => _showNewRooms = true)),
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
        width: 104,
        height: 30,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          border: Border.all(color: gold, width: 2),
          gradient: LinearGradient(colors: selected ? [Color(0xFFFF315B), redDark] : [Color(0xFFB00035), Color(0xFF59001B)]),
        ),
        child: Text(label, style: const TextStyle(color: Color(0xFFFFEBA7), fontWeight: FontWeight.w900, fontSize: 13)),
      ),
    );
  }

  Widget _buildLeaderboard() {
    final topRoom = _visibleRooms.isNotEmpty ? _visibleRooms.first : null;
    final topRoomImage = topRoom?.coverImageUrl;
    return Container(
      height: 154,
      margin: const EdgeInsets.symmetric(horizontal: 10),
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: gold, width: 3),
        gradient: const LinearGradient(
          colors: [Color(0xFF35104F), Color(0xFF7D32A9), Color(0xFF35104F)],
        ),
        boxShadow: [BoxShadow(color: deepPurple.withValues(alpha: 0.25), blurRadius: 8)],
      ),
      child: Column(
        children: [
          const Text(
            '✦  TOP LIVE ROOM  ✦',
            style: TextStyle(
              color: Color(0xFFFFE58A),
              fontWeight: FontWeight.w900,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: Center(
              child: InkWell(
                onTap: () {
                  if (topRoom != null) {
                    _enterRoom(
                      topRoom,
                      isHost: topRoom.ownerId ==
                          Supabase.instance.client.auth.currentUser?.id,
                    );
                  } else {
                    _showRoomRanking('Top Live Room');
                  }
                },
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 174,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: gold,
                          border: Border.all(color: const Color(0xFFFFF0B8), width: 2),
                          boxShadow: const [
                            BoxShadow(color: Color(0x99FFD45A), blurRadius: 9),
                          ],
                        ),
                        child: CircleAvatar(
                          radius: 25,
                          backgroundColor: deepPurple,
                          backgroundImage: topRoomImage != null && topRoomImage.isNotEmpty
                              ? NetworkImage(topRoomImage)
                              : null,
                          child: topRoomImage == null || topRoomImage.isEmpty
                              ? const Icon(Icons.person, color: gold, size: 29)
                              : null,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        width: 150,
                        height: 66,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(13),
                          ),
                          border: Border.all(color: gold, width: 1.8),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFFFD84D), Color(0xFFB91C45)],
                          ),
                          boxShadow: const [
                            BoxShadow(color: Color(0x66500070), blurRadius: 6),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'TOP 1',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 19,
                                shadows: [Shadow(color: Colors.black54, blurRadius: 3)],
                              ),
                            ),
                            Text(
                              topRoom?.roomName ?? 'No live room',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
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

  Widget _buildCountryFilters() {
    return SizedBox(
      height: 32,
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
            selectedColor: redButton,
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
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: rooms.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 6,
          mainAxisSpacing: 6,
          childAspectRatio: 0.90,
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
          gradient: const LinearGradient(colors: [deepPurple, Color(0xFF8B4AC2)]),
          boxShadow: [BoxShadow(color: deepPurple.withValues(alpha: 0.18), blurRadius: 5, offset: const Offset(0, 2))],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (room.coverImageUrl != null && room.coverImageUrl!.isNotEmpty)
              Image.network(room.coverImageUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const ColoredBox(color: deepPurple))
            else
              const ColoredBox(color: deepPurple),
            const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.transparent, Color(0xCC170526)]))),
            Positioned(
              left: 8,
              top: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: Colors.red, borderRadius: BorderRadius.circular(12)),
                child: const Text('● LIVE', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 8)),
              ),
            ),
            Positioned(
              right: 7,
              top: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12)),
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
                  Text(room.roomName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 11)),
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
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      color: deepPurple,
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
