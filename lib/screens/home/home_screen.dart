
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/live_room.dart';
import '../../services/live_room_service.dart';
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
  final PageController _bannerController = PageController();

  Timer? _bannerTimer;

  bool _loading = true;
  bool _creatingRoom = false;
  String? _error;
  String _searchQuery = '';
  String _selectedTab = 'Hot';

  List<String> _bannerUrls = [];
  int _currentBannerIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadRooms();
    _loadBannerPhotos();
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _bannerController.dispose();
    super.dispose();
  }

  List<String> _parseBannerUrls(dynamic value) {
    if (value is List) {
      return value
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList();
    }

    if (value is String && value.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(value);

        if (decoded is List) {
          return decoded
              .map((item) => item.toString().trim())
              .where((item) => item.isNotEmpty)
              .toList();
        }

        return [value.trim()];
      } catch (_) {
        return [value.trim()];
      }
    }

    return [];
  }

  Future<void> _loadBannerPhotos() async {
    try {
      final client = Supabase.instance.client;

      final response = await client
          .from('app_control_settings')
          .select('setting_value')
          .eq('setting_key', 'banner_photo_urls')
          .maybeSingle();

      List<String> urls = _parseBannerUrls(
        response?['setting_value'],
      );

      if (urls.isEmpty) {
        final oldResponse = await client
            .from('app_control_settings')
            .select('setting_value')
            .eq('setting_key', 'banner_photo_url')
            .maybeSingle();

        final oldUrl = oldResponse?['setting_value'];

        if (oldUrl is String && oldUrl.trim().isNotEmpty) {
          urls = [oldUrl.trim()];
        }
      }

      if (!mounted) return;

      setState(() {
        _bannerUrls = urls;
        _currentBannerIndex = 0;
      });

      if (_bannerController.hasClients) {
        _bannerController.jumpToPage(0);
      }

      _startBannerTimer();
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _bannerUrls = [];
        _currentBannerIndex = 0;
      });

      _startBannerTimer();
    }
  }

  void _startBannerTimer() {
    _bannerTimer?.cancel();

    if (_bannerUrls.length <= 1) return;

    _bannerTimer = Timer.periodic(
      const Duration(milliseconds: 4500),
      (_) {
        if (!mounted ||
            !_bannerController.hasClients ||
            _bannerUrls.length <= 1) {
          return;
        }

        final nextIndex =
            (_currentBannerIndex + 1) % _bannerUrls.length;

        _bannerController.animateToPage(
          nextIndex,
          duration: const Duration(milliseconds: 550),
          curve: Curves.easeInOut,
        );
      },
    );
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

      final matchesMine =
          _selectedTab != 'Mine' || room.ownerId == userId;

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
        title: const Text(
          'Search Rooms',
          style: TextStyle(color: gold),
        ),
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
            style: FilledButton.styleFrom(
              backgroundColor: purple,
            ),
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text),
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
        MaterialPageRoute(
          builder: (_) => const CreateRoomScreen(),
        ),
      );

      if (!mounted || roomId == null || roomId.trim().isEmpty) {
        return;
      }

      await _loadRooms();

      final room =
          await LiveRoomService.instance.getRoom(roomId);

      if (room == null) {
        _toast('Room created, but room details could not be loaded.');
        return;
      }

      await _enterRoom(room, isHost: true);
    } catch (error) {
      _toast('Could not open room: $error');
    } finally {
      if (mounted) {
        setState(() => _creatingRoom = false);
      }
    }
  }

  Future<void> _enterRoom(
    LiveRoom room, {
    required bool isHost,
  }) async {
    if (room.roomId.trim().isEmpty) {
      _toast('Room ID not found.');
      return;
    }

    const allowedSeats = [10, 12, 15, 20, 30];

    final seats = allowedSeats.contains(room.seatCount)
        ? room.seatCount
        : 12;

    try {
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

      if (mounted) {
        await _loadRooms();
      }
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
        title: const Text(
          'Ranking',
          style: TextStyle(color: gold),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: top.isEmpty
              ? const Text(
                  'No live rooms available yet.',
                  style: TextStyle(color: Colors.white),
                )
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: top.length,
                  itemBuilder: (context, index) {
                    final room = top[index];

                    return ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        backgroundColor: purple,
                        child: Text(
                          '${index + 1}',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                      title: Text(
                        room.roomName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white),
                      ),
                      subtitle: Text(
                        '${room.viewerCount} viewers',
                        style: const TextStyle(color: gold),
                      ),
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
        title: Text(
          title,
          style: const TextStyle(color: gold),
        ),
        content: Text(
          '$title features will be available here.',
          style: const TextStyle(color: Colors.white),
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
                  onRefresh: () async {
                    await Future.wait([
                      _loadRooms(),
                      _loadBannerPhotos(),
                    ]);
                  },
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 14),
                    children: [
                      const SizedBox(height: 7),
                      _buildContactBanner(),
                      const SizedBox(height: 9),
                      _buildFeatureCards(),
                      const SizedBox(height: 11),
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
          colors: [
            Color(0xFF17002C),
            Color(0xFF4A087C),
            Color(0xFF210039),
          ],
        ),
        border: Border(
          bottom: BorderSide(
            color: gold.withValues(alpha: 0.75),
            width: 1.2,
          ),
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0xAA9D19FF),
            blurRadius: 12,
          ),
        ],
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
                colors: [
                  Color(0xFF8E20D5),
                  Color(0xFF31004F),
                ],
              ),
              border: Border.all(color: gold, width: 1.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0xAAE58BFF),
                  blurRadius: 8,
                ),
              ],
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              tooltip: 'Search',
              onPressed: _openSearch,
              icon: const Icon(
                Icons.search_rounded,
                color: Colors.white,
                size: 22,
              ),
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
                  colors: [
                    Color(0xFF9B28E8),
                    Color(0xFF3B005F),
                  ],
                ),
                border: Border.all(color: gold, width: 2.2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0xFFFFC94A),
                    blurRadius: 8,
                  ),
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
                        strokeWidth: 2,
                        color: gold,
                      ),
                    )
                  else
                    const Icon(
                      Icons.add_circle,
                      color: Colors.white,
                      size: 18,
                    ),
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
            Icon(
              icon,
              color: selected ? gold : Colors.white70,
              size: 18,
            ),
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
                boxShadow: const [
                  BoxShadow(color: bright, blurRadius: 5),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactBanner() {
    if (_bannerUrls.isEmpty) {
      return _buildDefaultBanner();
    }

    return Column(
      children: [
        Container(
          height: 122,
          margin: const EdgeInsets.symmetric(horizontal: 10),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(color: gold, width: 2.5),
            boxShadow: const [
              BoxShadow(
                color: Color(0xCCB45CFF),
                blurRadius: 16,
                spreadRadius: 1,
              ),
              BoxShadow(
                color: Color(0x99FFD66B),
                blurRadius: 5,
              ),
            ],
          ),
          child: PageView.builder(
            controller: _bannerController,
            itemCount: _bannerUrls.length,
            onPageChanged: (index) {
              if (!mounted) return;
              setState(() => _currentBannerIndex = index);
            },
            itemBuilder: (context, index) {
              return Image.network(
                _bannerUrls[index],
                width: double.infinity,
                height: double.infinity,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;

                  return Container(
                    color: const Color(0xFF31004F),
                    alignment: Alignment.center,
                    child: const CircularProgressIndicator(
                      color: gold,
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return _buildDefaultBannerBackground();
                },
              );
            },
          ),
        ),
        if (_bannerUrls.length > 1) ...[
          const SizedBox(height: 7),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              _bannerUrls.length,
              (index) {
                final selected = index == _currentBannerIndex;

                return GestureDetector(
                  onTap: () {
                    _bannerController.animateToPage(
                      index,
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeInOut,
                    );
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    width: selected ? 19 : 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: selected ? gold : Colors.white54,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildDefaultBanner() {
    return InkWell(
      onTap: () => _showFeature('Weekly Star'),
      borderRadius: BorderRadius.circular(17),
      child: Container(
        height: 122,
        margin: const EdgeInsets.symmetric(horizontal: 10),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: gold, width: 2.5),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF16003B),
              Color(0xFF4B16A0),
              Color(0xFF9A43D8),
              Color(0xFF26004E),
            ],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0xCCB45CFF),
              blurRadius: 16,
              spreadRadius: 1,
            ),
            BoxShadow(
              color: Color(0x99FFD66B),
              blurRadius: 5,
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: _buildDefaultBannerBackground(),
            ),
            const Positioned(
              left: 15,
              top: 12,
              child: Icon(
                Icons.auto_awesome,
                color: Color(0xFFFFF0B5),
                size: 20,
              ),
            ),
            const Positioned(
              right: 18,
              top: 10,
              child: Icon(
                Icons.star_rounded,
                color: Color(0xFFFFE28B),
                size: 25,
              ),
            ),
            const Positioned(
              left: 24,
              bottom: 12,
              child: Icon(
                Icons.stars_rounded,
                color: Color(0xFFFFE28B),
                size: 30,
              ),
            ),
            const Positioned(
              right: 24,
              bottom: 10,
              child: Icon(
                Icons.workspace_premium_rounded,
                color: Color(0xFFFFE28B),
                size: 34,
              ),
            ),
            const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Weekly',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 37,
                      height: 0.95,
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                      letterSpacing: 1.2,
                      shadows: [
                        Shadow(
                          color: Colors.black87,
                          blurRadius: 5,
                          offset: Offset(2, 3),
                        ),
                        Shadow(
                          color: Color(0xFFFFE7A0),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    'STAR',
                    style: TextStyle(
                      color: Color(0xFFFFE6A0),
                      fontSize: 31,
                      height: 0.98,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 5,
                      shadows: [
                        Shadow(
                          color: Colors.black87,
                          blurRadius: 5,
                          offset: Offset(2, 3),
                        ),
                        Shadow(
                          color: Color(0xFFFFD45A),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDefaultBannerBackground() {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF16003B),
                Color(0xFF4B16A0),
                Color(0xFF9A43D8),
                Color(0xFF26004E),
              ],
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.center,
              radius: 1.15,
              colors: [
                const Color(0x66E8B8FF),
                Colors.transparent,
              ],
            ),
          ),
        ),
      ],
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
            const [
              Color(0xFF9C6819),
              Color(0xFF3A1600),
            ],
            _showRanking,
          ),
          _featureCard(
            'CP',
            Icons.favorite_rounded,
            const [
              Color(0xFFE21B9A),
              Color(0xFF5A064B),
            ],
            () => _showFeature('CP'),
          ),
          _featureCard(
            'Family',
            Icons.shield_rounded,
            const [
              Color(0xFF168E49),
              Color(0xFF06381E),
            ],
            () => _showFeature('Family'),
          ),
        ],
      ),
    );
  }

  Widget _featureCard(
    String title,
    IconData icon,
    List<Color> colors,
    VoidCallback onTap,
  ) {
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
              colors: colors,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x887A20B5),
                blurRadius: 6,
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFFFFEAA2),
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 3),
              Icon(icon, color: gold, size: 39),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRoomGrid() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(35),
        child: Center(
          child: CircularProgressIndicator(color: gold),
        ),
      );
    }

    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              'Could not load rooms: $_error',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _loadRooms,
              child: const Text('Try Again'),
            ),
          ],
        ),
      );
    }

    final rooms = _visibleRooms;

    if (rooms.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(28),
        child: Center(
          child: Text(
            'No live rooms available.',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
          ),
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
        itemBuilder: (context, index) {
          return _roomCard(rooms[index], index);
        },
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
          border: Border.all(
            color: frameColors[index % 3],
            width: 2,
          ),
          gradient: const LinearGradient(
            colors: [
              Color(0xFF230039),
              Color(0xFF6E16A0),
            ],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x886A0A9D),
              blurRadius: 6,
            ),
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
                errorBuilder: (_, __, ___) {
                  return const ColoredBox(color: deep);
                },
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
                    Color(0xEE21002F),
                  ],
                  stops: [0, 0.48, 1],
                ),
              ),
            ),
            Positioned(
              left: 7,
              top: 7,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: red,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: gold,
                    width: 0.8,
                  ),
                ),
                child: const Text(
                  '● LIVE',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 8,
                  ),
                ),
              ),
            ),
            Positioned(
              right: 7,
              top: 7,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '♟ ${room.viewerCount}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 10,
                  ),
                ),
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
                    color: gold.withValues(alpha: 0.7),
                    width: 0.8,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      room.roomName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      room.category.isEmpty
                          ? "Let's chat!"
                          : room.category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 9,
                      ),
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
                    colors: [
                      Color(0xFFFFE78A),
                      Color(0xFF9D4A00),
                    ],
                  ),
                  border: Border.all(
                    color: Colors.white,
                    width: 1,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0xAAFFD45A),
                      blurRadius: 5,
                    ),
                  ],
                ),
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 19,
                  ),
                ),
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
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 4,
      ),
      decoration: const BoxDecoration(
        color: deep,
        border: Border(
          top: BorderSide(
            color: gold,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.graphic_eq_rounded,
            color: gold,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              widget.miniVoiceRoomName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (widget.onMiniVoiceReturn != null)
            IconButton(
              onPressed: widget.onMiniVoiceReturn,
              icon: const Icon(
                Icons.open_in_full,
                color: gold,
              ),
            ),
          if (widget.onMiniVoiceExit != null)
            IconButton(
              onPressed: () async {
                await widget.onMiniVoiceExit!.call();
              },
              icon: const Icon(
                Icons.close_rounded,
                color: Colors.white,
              ),
            ),
        ],
      ),
    );
  }
}
