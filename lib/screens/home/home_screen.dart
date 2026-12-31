import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'home_banner_widget.dart';
import '../profile/profile_screen.dart';
import '../message/message_screen.dart';
import '../room/create_room_screen.dart';
import '../room/room_screen.dart';
import '../../services/room_data_service.dart';
import '../../game/game_center_screen.dart';
import '../../services/zego_service.dart';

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
  static const Color darkGreen = Color(0xFF32104F);
  static const Color mainGreen = Color(0xFF7135B8);
  static const Color brightGreen = Color(0xFFB76BFF);
  static const Color lightGreen = Color(0xFFF7F0FF);
  static const Color gold = Color(0xFFFFD45C);
  static const Color white = Colors.white;

  int selectedTop = 1;
  int selectedCountry = 0;
  int selectedBottom = 0;
  bool _showNewRooms = false;

  String searchQuery = '';
  bool _roomsLoading = true;
  String? _roomsError;

  final List<String> topTabs = [
    'Following',
    'Party',
    'Live',
  ];

  final List<String> countries = [
    '🌍 All',
    '🇧🇩 Bangladesh',
    '🇵🇭 Philippines',
    '🇵🇰 Pakistan',
    '🇮🇳 India',
  ];

  final List<Map<String, dynamic>> rooms = [];

  @override
  void initState() {
    super.initState();
    _loadRooms();
  }

  Future<void> _loadRooms() async {
    if (!mounted) return;

    setState(() {
      _roomsLoading = true;
      _roomsError = null;
    });

    try {
      final data = await RoomDataService.instance.getLiveRooms();

      // Only show rooms with at least one recently active member.
      final cutoff = DateTime.now()
          .toUtc()
          .subtract(const Duration(seconds: 90))
          .toIso8601String();
      final presenceRows = await Supabase.instance.client
          .from('live_room_members')
          .select('room_id')
          .gte('last_seen', cutoff);
      final activeRoomIds = presenceRows
          .map<String>((row) => row['room_id'].toString())
          .toSet();

      final loadedRooms = data.where((row) {
        return activeRoomIds.contains((row['room_id'] ?? '').toString());
      }).map((row) {
        final roomId = (row['room_id'] ?? '').toString();
        final roomName =
            (row['room_name'] ?? row['name'] ?? 'Fresh Live Room')
                .toString();

        final seats = int.tryParse(
              (row['seat_count'] ?? 12).toString(),
            ) ??
            12;

        final category = (row['category'] ?? 'Party').toString();

        return <String, dynamic>{
          'roomID': roomId,
          'name': roomName,
          'publicId': (row['public_id'] ?? '').toString(),
          'ownerId': (row['owner_id'] ?? '').toString(),
          'imageUrl': (row['room_image_url'] ?? '').toString(),
          'country': _countryName(row['country']),
          'viewers': (row['viewer_count'] ?? 0).toString(),
          'vip': 'LIVE',
          'emoji': '🎤',
          'color': mainGreen,
          'seats': seats,
          'category': category,
          'isPrivate': row['is_private'] == true,
          'isFollowing': true,
          'isLive': true,
          'isParty': true,
          'createdAt': (row['created_at'] ?? '').toString(),
        };
      }).where((room) {
        return room['roomID'].toString().isNotEmpty;
      }).toList();

      if (!mounted) return;

      setState(() {
        rooms
          ..clear()
          ..addAll(loadedRooms);
        _roomsLoading = false;
      });
    } catch (error) {
      debugPrint('Live rooms loading error: $error');

      if (!mounted) return;

      setState(() {
        _roomsLoading = false;
        _roomsError = error.toString();
      });
    }
  }

  String _countryName(dynamic value) {
    final country = (value ?? 'Bangladesh').toString();

    if (country.toLowerCase().contains('philippines')) {
      return '🇵🇭 Philippines';
    }
    if (country.toLowerCase().contains('pakistan')) {
      return '🇵🇰 Pakistan';
    }
    if (country.toLowerCase().contains('india')) {
      return '🇮🇳 India';
    }

    return '🇧🇩 Bangladesh';
  }

  List<Map<String, dynamic>> get visibleRooms {
    return rooms.where((room) {
      final countryMatch = selectedCountry == 0 ||
          room['country'] == countries[selectedCountry];

      bool tabMatch = true;

      if (selectedTop == 0) {
        tabMatch = room['isFollowing'] == true;
      } else if (selectedTop == 2) {
        tabMatch = room['isLive'] == true;
      } else {
        tabMatch = room['isParty'] == true;
      }

      final query = searchQuery.trim().toLowerCase();

      final searchMatch = query.isEmpty ||
          room['name'].toString().toLowerCase().contains(query) ||
          room['roomID'].toString().toLowerCase().contains(query);

      return countryMatch && tabMatch && searchMatch;
    }).toList();
  }

  bool _openingMyRoom = false;

  /// Opens the current user's already-created room.
  /// A new room is created only when no owned room exists.
  Future<void> _openMyRoomOrCreate() async {
    if (_openingMyRoom) return;

    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null || userId.isEmpty) {
      _showMessage('প্রথমে লগইন করুন।');
      return;
    }

    setState(() => _openingMyRoom = true);

    try {
      // Query all rooms directly; do not use the Home list because that
      // list intentionally hides rooms without recent active members.
      final data = await RoomDataService.instance.getLiveRooms();

      final ownedRooms = data.where((row) {
        return (row['owner_id'] ?? '').toString() == userId &&
            (row['room_id'] ?? '').toString().trim().isNotEmpty;
      }).toList();

      if (ownedRooms.isNotEmpty) {
        // Prefer the most recently created room when the user owns more
        // than one, while remaining compatible with rows without created_at.
        ownedRooms.sort((a, b) {
          final aDate = DateTime.tryParse(
            (a['created_at'] ?? '').toString(),
          );
          final bDate = DateTime.tryParse(
            (b['created_at'] ?? '').toString(),
          );
          if (aDate == null && bDate == null) return 0;
          if (aDate == null) return 1;
          if (bDate == null) return -1;
          return bDate.compareTo(aDate);
        });

        final row = ownedRooms.first;
        final roomId = (row['room_id'] ?? '').toString().trim();
        final roomName =
            (row['room_name'] ?? row['name'] ?? 'Fresh Live Room')
                .toString();
        final seats = int.tryParse(
              (row['seat_count'] ?? 12).toString(),
            ) ??
            12;

        if (!mounted) return;
        await _joinRoom({
          'roomID': roomId,
          'name': roomName,
          'seats': seats,
        });
      } else {
        if (!mounted) return;
        await _openCreateRoom();
      }
    } catch (error) {
      debugPrint('Open my room error: $error');
      _showMessage('আপনার রুম খুঁজে পাওয়া যায়নি। ইন্টারনেট সংযোগ পরীক্ষা করে আবার চেষ্টা করুন।');
    } finally {
      if (mounted) {
        setState(() => _openingMyRoom = false);
      }
    }
  }

  Future<void> _openCreateRoom() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => const CreateRoomScreen(),
      ),
    );

    if (!mounted || result == null) return;

    final roomName = (result['name'] ?? '').toString().trim();
    final roomID = (result['roomID'] ?? '').toString().trim();

    if (roomName.isEmpty || roomID.isEmpty) {
      _showMessage('রুমের তথ্য সঠিক নয়। আবার চেষ্টা করুন।');
      return;
    }

    final seatCount =
        int.tryParse((result['seats'] ?? 12).toString()) ?? 12;

    setState(() {
      selectedTop = 1;
      selectedCountry = 0;
      selectedBottom = 0;
      searchQuery = '';
    });

    // Immediately enter the room that was just created.
    await _joinRoom({
      'name': roomName,
      'roomID': roomID,
      'seats': seatCount,
    });
  }

  Future<void> _joinRoom(Map<String, dynamic> room) async {
    final roomID =
        (room['roomID'] ?? room['room_id'] ?? '').toString().trim();

    if (roomID.isEmpty) {
      _showMessage('রুম আইডি পাওয়া যায়নি।');
      return;
    }

    String roomName = (room['name'] ?? 'Fresh Live').toString();

    int seatCount =
        int.tryParse((room['seats'] ?? 12).toString()) ?? 12;

    try {
      final savedRoom =
          await RoomDataService.instance.getLiveRoom(roomID);

      if (savedRoom != null) {
        final savedName =
            (savedRoom['room_name'] ?? savedRoom['name'] ?? '')
                .toString()
                .trim();

        if (savedName.isNotEmpty) {
          roomName = savedName;
        }

        seatCount = int.tryParse(
              (savedRoom['seat_count'] ??
                      savedRoom['seats'] ??
                      seatCount)
                  .toString(),
            ) ??
            seatCount;
      }
    } catch (error) {
      debugPrint('Room details loading error: $error');
    }

    if (!mounted) return;

    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => RoomScreen(
          roomName: roomName,
          roomID: roomID,
          seatCount: seatCount,
        ),
      ),
    );

    // Refresh after returning from the room so newly created rooms
    // and their uploaded cover images appear in the Home list.
    if (mounted) await _loadRooms();
  }

  Future<void> _openSearch() async {
    final controller = TextEditingController(text: searchQuery);

    await showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: darkGreen,
          title: const Text(
            'Search Rooms',
            style: TextStyle(color: white),
          ),
          content: TextField(
            controller: controller,
            autofocus: true,
            style: const TextStyle(color: white),
            decoration: InputDecoration(
              hintText: 'রুমের নাম লিখুন',
              hintStyle: const TextStyle(color: Colors.white54),
              prefixIcon: const Icon(
                Icons.search,
                color: brightGreen,
              ),
              enabledBorder: OutlineInputBorder(
                borderSide: const BorderSide(color: brightGreen),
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
            ElevatedButton(
              onPressed: () {
                setState(() {
                  searchQuery = controller.text.trim();
                });
                Navigator.pop(dialogContext);
              },
              child: const Text('Search'),
            ),
          ],
        );
      },
    );

    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: lightGreen,
      body: IndexedStack(
        index: selectedBottom,
        children: [
          _buildHomePage(),
          const GameCenterScreen(),
          _buildSimplePage('Discover', Icons.explore),
          const MessageScreen(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.miniVoiceMode) _buildMiniVoiceBar(),
          _buildBottomNavigation(),
        ],
      ),
    );
  }

  Widget _buildHomePage() {
    return SafeArea(
      bottom: false,
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF3B1167), Color(0xFF8B4AC2), Color(0xFFFFF8FF)],
            stops: [0, 0.24, 0.62],
          ),
        ),
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: RefreshIndicator(
                color: mainGreen,
                onRefresh: _loadRooms,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    children: [
                      const SizedBox(height: 5),
                      _buildBanner(),
                      const SizedBox(height: 8),
                      _buildSpecialCards(),
                      const SizedBox(height: 8),
                      _buildHotNewTabs(),
                      const SizedBox(height: 5),
                      _buildLeaderboard(),
                      const SizedBox(height: 7),
                      _buildCountryList(),
                      _buildRoomGrid(),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      height: 76,
      padding: const EdgeInsets.fromLTRB(12, 5, 9, 4),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF32104F), Color(0xFF7135B8), Color(0xFFB76BFF)],
        ),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => setState(() => selectedTop = 0),
            child: _headerTab('Mine', selectedTop == 0),
          ),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: () => setState(() => selectedTop = 1),
            child: _headerTab('Hot', selectedTop == 1),
          ),
          const Spacer(),
          IconButton(
            tooltip: 'আমার রুম',
            onPressed: _openingMyRoom ? null : _openMyRoomOrCreate,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 42, height: 42),
            icon: _openingMyRoom
                ? const SizedBox(width: 19, height: 19,
                    child: CircularProgressIndicator(strokeWidth: 2, color: white))
                : const Icon(Icons.home_rounded, color: gold, size: 27),
          ),
          IconButton(
            onPressed: _openSearch,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 42, height: 42),
            icon: const Icon(Icons.search, color: gold, size: 27),
          ),
        ],
      ),
    );
  }

  Widget _headerTab(String label, bool selected) {
    return Container(
      padding: const EdgeInsets.fromLTRB(3, 8, 3, 7),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(
          color: selected ? gold : Colors.transparent,
          width: 3,
        )),
      ),
      child: Text(label, style: TextStyle(
        color: selected ? const Color(0xFFFFF0A8) : Colors.white70,
        fontSize: 19,
        fontWeight: FontWeight.w900,
      )),
    );
  }

  Widget _buildBanner() {
    return const HomeBannerCarousel();
  }

  Widget _buildSpecialCards() {
    final items = [
      {'title': 'Wealth', 'icon': Icons.workspace_premium, 'c1': const Color(0xFF4B1878), 'c2': const Color(0xFF23063F)},
      {'title': 'Charm', 'icon': Icons.favorite, 'c1': const Color(0xFFC02B91), 'c2': const Color(0xFF5B0B65)},
      {'title': 'Room', 'icon': Icons.meeting_room, 'c1': const Color(0xFF7435B8), 'c2': const Color(0xFF2B0752)},
    ];
    return SizedBox(
      height: 105,
      child: Row(
        children: List.generate(items.length, (index) {
          final item = items[index];
          return Expanded(
            child: Container(
              margin: EdgeInsets.only(left: index == 0 ? 8 : 3, right: index == 2 ? 8 : 3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: gold, width: 2),
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: [item['c1'] as Color, item['c2'] as Color]),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(.22), blurRadius: 5, offset: const Offset(0, 2))],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(item['icon'] as IconData, color: gold, size: 25),
                  const SizedBox(height: 1),
                  Text(item['title'] as String, style: const TextStyle(color: Color(0xFFFFE58A), fontWeight: FontWeight.w900, fontSize: 14)),
                  const SizedBox(height: 3),
                  Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                    _rankMiniAvatar(index), _rankMiniAvatar(index + 3), _rankMiniAvatar(index + 6),
                  ]),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _rankMiniAvatar(int index) {
    final room = rooms.isEmpty ? null : rooms[index % rooms.length];
    return Container(
      width: 29, height: 29,
      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: gold, width: 1.5), color: const Color(0xFF4A176D)),
      clipBehavior: Clip.antiAlias,
      child: room == null
          ? const Icon(Icons.person, color: Colors.white70, size: 18)
          : _roomCoverImage(room, width: 29, height: 29,
              fallback: const Icon(Icons.person, color: Colors.white70, size: 18)),
    );
  }

  Widget _buildHotNewTabs() {
    return Row(
      children: [
        const SizedBox(width: 12),
        _hotNewButton('Hot', Icons.local_fire_department, !_showNewRooms, () => setState(() => _showNewRooms = false)),
        const SizedBox(width: 10),
        _hotNewButton('New', Icons.new_releases, _showNewRooms, () => setState(() => _showNewRooms = true)),
      ],
    );
  }

  Widget _hotNewButton(String label, IconData icon, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 37, width: 145,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: gold, width: 1.8),
          gradient: LinearGradient(colors: selected
              ? [const Color(0xFFB76BFF), const Color(0xFF4B147C)]
              : [const Color(0xFF6E329F), const Color(0xFF260943)]),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(.18), blurRadius: 4, offset: const Offset(0, 2))],
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: gold, size: 18), const SizedBox(width: 7),
          Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
        ]),
      ),
    );
  }

  Widget _buildLeaderboard() {
    final list = [...rooms];
    if (_showNewRooms) {
      list.sort((a, b) {
        final aDate = DateTime.tryParse((a['createdAt'] ?? '').toString());
        final bDate = DateTime.tryParse((b['createdAt'] ?? '').toString());
        if (aDate == null && bDate == null) return 0;
        if (aDate == null) return 1;
        if (bDate == null) return -1;
        return bDate.compareTo(aDate);
      });
    }
    final podium = list.take(3).toList();
    return Container(
      margin: const EdgeInsets.fromLTRB(9, 3, 9, 3),
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: gold, width: 3),
        gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Color(0xFF4D1878), Color(0xFF210638)]),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(.22), blurRadius: 7, offset: const Offset(0, 3))],
      ),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.auto_awesome, color: gold, size: 18),
          const SizedBox(width: 6),
          const Text('TOP LIVE ROOMS', style: TextStyle(color: Color(0xFFFFE58A), fontSize: 15, fontWeight: FontWeight.w900, letterSpacing: 1)),
          const SizedBox(width: 6),
          const Icon(Icons.auto_awesome, color: gold, size: 18),
        ]),
        const SizedBox(height: 9),
        SizedBox(height: 150, child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: _podiumItem(podium.length > 1 ? podium[1] : null, 2, 94)),
            Expanded(child: _podiumItem(podium.isNotEmpty ? podium[0] : null, 1, 126)),
            Expanded(child: _podiumItem(podium.length > 2 ? podium[2] : null, 3, 94)),
          ],
        )),
      ]),
    );
  }

  Widget _podiumItem(Map<String, dynamic>? room, int rank, double height) {
    final frameColor = rank == 1 ? const Color(0xFFFFD34D) : rank == 2 ? const Color(0xFFD9C7FF) : const Color(0xFF75BFFF);
    return GestureDetector(
      onTap: room == null ? null : () => _joinRoom(room),
      child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
        Container(
          width: rank == 1 ? 76 : 66, height: rank == 1 ? 76 : 66,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: frameColor, width: 3), color: const Color(0xFF6D329C)),
          clipBehavior: Clip.antiAlias,
          child: room == null
              ? const Icon(Icons.person, color: Colors.white70, size: 34)
              : ClipOval(child: _roomCoverImage(room, width: 70, height: 70,
                  fallback: const Icon(Icons.mic, color: Colors.white, size: 30))),
        ),
        const SizedBox(height: 3),
        Text(room == null ? 'Fresh Live' : (room['publicId'] as String).isEmpty ? room['name'] as String : room['publicId'] as String,
          maxLines: 1, overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 10)),
        Container(
          width: double.infinity, height: height - 78,
          margin: const EdgeInsets.fromLTRB(5, 3, 5, 0),
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
            border: Border.all(color: frameColor, width: 1.5),
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [frameColor.withOpacity(.75), const Color(0xFF3A0D60)]),
          ),
          child: Center(child: Text('$rank', style: TextStyle(color: rank == 1 ? const Color(0xFF7A2100) : Colors.white, fontSize: 22, fontWeight: FontWeight.w900))),
        ),
      ]),
    );
  }

  Widget _buildHotRooms() {
    return Column(
      children: [
        _sectionTitle('Live Rooms', Icons.home_rounded),
        SizedBox(
          height: 88,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 3),
            children: [
              GestureDetector(
                onTap: _openCreateRoom,
                child: SizedBox(
                  width: 66,
                  child: Column(
                    children: [
                      Container(
                        width: 49,
                        height: 49,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFFE8CCFF),
                              Color(0xFF9A4DDB),
                              Color(0xFF7135B8),
                            ],
                          ),
                          border: Border.all(color: white, width: 2),
                        ),
                        child: const Icon(
                          Icons.add,
                          color: white,
                          size: 26,
                        ),
                      ),
                      const SizedBox(height: 3),
                      const Text(
                        'Create',
                        style: TextStyle(
                          color: darkGreen,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              ...rooms.where((room) =>
                  room['ownerId'].toString().isNotEmpty &&
                  room['publicId'].toString().isNotEmpty).map((room) {
                return GestureDetector(
                  onTap: () => _joinRoom(room),
                  child: SizedBox(
                    width: 67,
                    child: Column(
                      children: [
                        Container(
                          width: 51,
                          height: 51,
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                Color(0xFFE8CCFF),
                                Color(0xFF9A4DDB),
                                Color(0xFF4B1C73),
                              ],
                            ),
                          ),
                          child: ClipOval(
                            child: _roomCoverImage(
                              room,
                              width: 47,
                              height: 47,
                              fallback: Container(
                                color: room['color'] as Color,
                                alignment: Alignment.center,
                                child: Text(
                                  room['emoji'] as String,
                                  style: const TextStyle(fontSize: 23),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Text(
                            room['publicId'] as String,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: darkGreen,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ),
                        const Text(
                          '● Live',
                          style: TextStyle(
                            color: mainGreen,
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(9, 4, 9, 0),
      child: Row(
        children: [
          Icon(icon, color: mainGreen, size: 18),
          const SizedBox(width: 5),
          Text(
            title,
            style: const TextStyle(
              color: darkGreen,
              fontWeight: FontWeight.w900,
              fontSize: 11,
            ),
          ),
          const Spacer(),
          if (title == 'Live Rooms')
            GestureDetector(
              onTap: _loadRooms,
              child: const Text(
                'Refresh',
                style: TextStyle(
                  color: mainGreen,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCountryList() {
    return Column(
      children: [
        _sectionTitle('Country Filter', Icons.public),
        SizedBox(
          height: 39,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: 9,
              vertical: 5,
            ),
            itemCount: countries.length,
            itemBuilder: (context, index) {
              final selected = selectedCountry == index;

              return GestureDetector(
                onTap: () {
                  setState(() {
                    selectedCountry = index;
                  });
                },
                child: Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 9),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFFE8CCFF)
                        : white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: selected
                          ? mainGreen
                          : const Color(0xFFE8D9F5),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    countries[index],
                    style: TextStyle(
                      color: selected ? darkGreen : Colors.black54,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildRoomGrid() {
    final filteredRooms = visibleRooms;

    if (_roomsLoading) {
      return const Padding(
        padding: EdgeInsets.all(30),
        child: Column(
          children: [
            CircularProgressIndicator(color: mainGreen),
            SizedBox(height: 10),
            Text(
              'রুম লোড হচ্ছে...',
              style: TextStyle(color: darkGreen),
            ),
          ],
        ),
      );
    }

    if (_roomsError != null) {
      return Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          children: [
            const Icon(
              Icons.cloud_off,
              color: mainGreen,
              size: 42,
            ),
            const SizedBox(height: 8),
            const Text(
              'রুম লোড করা যায়নি',
              style: TextStyle(
                color: darkGreen,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: _loadRooms,
              child: const Text(
                'আবার চেষ্টা করুন',
                style: TextStyle(color: mainGreen),
              ),
            ),
          ],
        ),
      );
    }

    if (filteredRooms.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          children: [
            const Icon(
              Icons.meeting_room_outlined,
              color: mainGreen,
              size: 42,
            ),
            const SizedBox(height: 8),
            const Text(
              'কোনো রুম পাওয়া যায়নি',
              style: TextStyle(
                color: darkGreen,
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  selectedTop = 1;
                  selectedCountry = 0;
                  searchQuery = '';
                });
                _loadRooms();
              },
              child: const Text(
                'Reset Filters',
                style: TextStyle(color: mainGreen),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        _sectionTitle('Live Rooms', Icons.play_circle_fill),
        GridView.builder(
          padding: const EdgeInsets.fromLTRB(7, 3, 7, 8),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: filteredRooms.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 6,
            mainAxisSpacing: 6,
            childAspectRatio: 0.88,
          ),
          itemBuilder: (context, index) {
            return _buildRoomCard(filteredRooms[index]);
          },
        ),
      ],
    );
  }

  Widget _buildRoomCard(Map<String, dynamic> room) {
    return GestureDetector(
      onTap: () => _joinRoom(room),
      child: Container(
        decoration: BoxDecoration(
          color: white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFFE9DDF5),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: mainGreen.withOpacity(0.08),
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            Expanded(
              flex: 7,
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      room['color'] as Color,
                      darkGreen,
                    ],
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: 6,
                      top: 6,
                      child: Icon(
                        Icons.auto_awesome,
                        color: white.withOpacity(0.3),
                        size: 23,
                      ),
                    ),
                    Positioned.fill(
                      child: _roomCoverImage(
                        room,
                        width: double.infinity,
                        height: double.infinity,
                        fallback: Center(
                          child: Text(
                            room['emoji'] as String,
                            style: const TextStyle(fontSize: 44),
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withOpacity(0.10),
                              Colors.transparent,
                              Colors.black.withOpacity(0.22),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE53935),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: const Text(
                          '● LIVE',
                          style: TextStyle(
                            color: white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.remove_red_eye,
                              color: white,
                              size: 11,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              room['viewers'] as String,
                              style: const TextStyle(
                                color: white,
                                fontSize: 9,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 6,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFFE8CCFF),
                                Color(0xFF9A4DDB),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(color: white, width: 1),
                          ),
                          child: Text(
                            room['vip'] as String,
                            style: const TextStyle(
                              color: darkGreen,
                              fontWeight: FontWeight.w900,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(7, 5, 7, 5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      room['name'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.black87,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      room['country'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 9,
                      ),
                    ),
                    const Spacer(),
                    SizedBox(
                      width: double.infinity,
                      height: 23,
                      child: ElevatedButton(
                        onPressed: () => _joinRoom(room),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: mainGreen,
                          foregroundColor: white,
                          padding: EdgeInsets.zero,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          'Join Room',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 9,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _roomCoverImage(
    Map<String, dynamic> room, {
    required double width,
    required double height,
    required Widget fallback,
  }) {
    final imageUrl = (room['imageUrl'] ?? '').toString().trim();

    if (imageUrl.isEmpty) return fallback;

    return Image.network(
      imageUrl,
      width: width,
      height: height,
      fit: BoxFit.cover,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return fallback;
      },
      errorBuilder: (context, error, stackTrace) => fallback,
    );
  }

  Widget _buildMiniVoiceBar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(8, 6, 7, 6),
      decoration: const BoxDecoration(
        color: Color(0xFF260D3D),
        border: Border(
          top: BorderSide(color: Color(0xFFB76BFF), width: 1.2),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Container(
              width: 35,
              height: 35,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: brightGreen, width: 1.5),
                color: mainGreen.withOpacity(0.25),
              ),
              child: const Icon(
                Icons.graphic_eq_rounded,
                color: brightGreen,
                size: 22,
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: ValueListenableBuilder<Set<String>>(
                valueListenable: ZegoService.instance.activeStreamIds,
                builder: (context, streams, _) {
                  final connected = ZegoService.instance.isJoined;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.miniVoiceRoomName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        connected
                            ? 'মাইক্রোফোন সংযুক্ত • ${streams.length} voice'
                            : 'ভয়েস সংযোগ বিচ্ছিন্ন',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: connected ? brightGreen : Colors.orangeAccent,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(width: 5),
            TextButton(
              onPressed: widget.onMiniVoiceReturn,
              style: TextButton.styleFrom(
                foregroundColor: white,
                backgroundColor: mainGreen,
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
              child: const Text('রুমে ফিরুন', style: TextStyle(fontSize: 11)),
            ),
            const SizedBox(width: 4),
            IconButton(
              tooltip: 'Exit room',
              onPressed: widget.onMiniVoiceExit == null
                  ? null
                  : () => widget.onMiniVoiceExit!.call(),
              constraints: const BoxConstraints.tightFor(width: 36, height: 38),
              padding: EdgeInsets.zero,
              icon: const Icon(
                Icons.power_settings_new_rounded,
                color: gold,
                size: 22,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSimplePage(String title, IconData icon) {
    return Scaffold(
      backgroundColor: const Color(0xFFFBF8FF),
      appBar: AppBar(
        title: Text(title),
        backgroundColor: darkGreen,
        foregroundColor: white,
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 70, color: mainGreen),
            const SizedBox(height: 12),
            Text(
              '$title Coming Soon',
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: darkGreen,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNavigation() {
    final items = [
      {'icon': Icons.home_rounded, 'title': 'Home'},
      {'icon': Icons.sports_esports, 'title': 'Game'},
      {'icon': Icons.explore, 'title': 'Discover'},
      {'icon': Icons.chat_bubble_outline, 'title': 'Message'},
      {'icon': Icons.person_outline, 'title': 'Profile'},
    ];

    return Container(
      decoration: BoxDecoration(
        color: white,
        border: const Border(
          top: BorderSide(
            color: Color(0xFFE1C9F5),
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: mainGreen.withOpacity(0.10),
            blurRadius: 7,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      padding: const EdgeInsets.only(top: 4, bottom: 3),
      child: SafeArea(
        top: false,
        child: Row(
          children: List.generate(items.length, (index) {
            final selected = selectedBottom == index;

            return Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  setState(() {
                    selectedBottom = index;
                  });
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      items[index]['icon'] as IconData,
                      color: selected ? mainGreen : Colors.blueGrey,
                      size: 20,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      items[index]['title'] as String,
                      style: TextStyle(
                        color: selected ? mainGreen : Colors.blueGrey,
                        fontSize: 9,
                        fontWeight: selected
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: mainGreen,
      ),
    );
  }
}
