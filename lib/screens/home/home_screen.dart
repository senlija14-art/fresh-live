
import 'package:flutter/material.dart';

import '../profile/profile_screen.dart';
import '../message/message_screen.dart';
import '../room/create_room_screen.dart';
import '../room/room_screen.dart';
import '../../game/game_center_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const Color darkGreen = Color(0xFF004D32);
  static const Color mainGreen = Color(0xFF008B45);
  static const Color brightGreen = Color(0xFF19D66B);
  static const Color lightGreen = Color(0xFFE8FFF0);
  static const Color gold = Color(0xFFFFD45C);
  static const Color white = Colors.white;

  int selectedTop = 1;
  int selectedCountry = 0;
  int selectedBottom = 0;

  String searchQuery = '';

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

  final List<Map<String, dynamic>> rooms = [
    {
      'roomID': 'demo_room_1',
      'name': 'আড্ডার আসর ❤️',
      'country': '🇧🇩 Bangladesh',
      'viewers': '128',
      'vip': 'SVIP1',
      'emoji': '👩🏻',
      'color': const Color(0xFF176B32),
      'seats': 12,
      'isFollowing': true,
      'isLive': true,
      'isParty': true,
    },
    {
      'roomID': 'demo_room_2',
      'name': 'বন্ধুদের আড্ডা',
      'country': '🇧🇩 Bangladesh',
      'viewers': '96',
      'vip': 'SVIP2',
      'emoji': '🧑🏻',
      'color': const Color(0xFF263D55),
      'seats': 12,
      'isFollowing': true,
      'isLive': true,
      'isParty': true,
    },
    {
      'roomID': 'demo_room_3',
      'name': 'গানের আসর 🎵',
      'country': '🇧🇩 Bangladesh',
      'viewers': '74',
      'vip': 'SVIP1',
      'emoji': '👩🏻‍🎤',
      'color': const Color(0xFF7939A5),
      'seats': 12,
      'isFollowing': false,
      'isLive': true,
      'isParty': true,
    },
    {
      'roomID': 'demo_room_4',
      'name': 'খোলামেলা আড্ডা',
      'country': '🇧🇩 Bangladesh',
      'viewers': '62',
      'vip': 'SVIP3',
      'emoji': '🧑🏽',
      'color': const Color(0xFF9B5726),
      'seats': 12,
      'isFollowing': false,
      'isLive': true,
      'isParty': true,
    },
  ];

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

  Future<void> _openCreateRoom() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => const CreateRoomScreen(),
      ),
    );

    if (!mounted || result == null) return;

    final roomName = (result['name'] ?? '').toString();
    final roomID = (result['roomID'] ?? '').toString();
    final seatCount =
        int.tryParse((result['seats'] ?? 12).toString()) ?? 12;

    if (roomName.trim().isEmpty || roomID.trim().isEmpty) {
      _showMessage('রুমের তথ্য সঠিক নয়। আবার চেষ্টা করুন।');
      return;
    }

    setState(() {
      rooms.insert(0, {
        'roomID': roomID,
        'name': roomName,
        'country': '🇧🇩 Bangladesh',
        'viewers': '1',
        'vip': 'HOST',
        'emoji': '🎤',
        'color': mainGreen,
        'seats': seatCount,
        'category': result['category'],
        'isPrivate': result['isPrivate'] ?? false,
        'isHost': true,
        'isFollowing': true,
        'isLive': true,
        'isParty': true,
      });

      selectedTop = 1;
      selectedCountry = 0;
      searchQuery = '';
    });

    _showMessage('তোমার রুম তৈরি হয়েছে!');
  }

  void _joinRoom(Map<String, dynamic> room) {
    final roomID = room['roomID']?.toString() ?? '';
    final roomName = room['name']?.toString() ?? 'Fresh Live';
    final seatCount =
        int.tryParse(room['seats'].toString()) ?? 12;

    if (roomID.isEmpty) {
      _showMessage('রুম আইডি পাওয়া যায়নি।');
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RoomScreen(
          roomName: roomName,
          roomID: roomID,
          seatCount: seatCount,
        ),
      ),
    );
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
      bottomNavigationBar: _buildBottomNavigation(),
    );
  }

  // HOME PAGE

  Widget _buildHomePage() {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  _buildBanner(),
                  _buildSpecialCards(),
                  _buildHotRooms(),
                  _buildCountryList(),
                  _buildRoomGrid(),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // TOP HEADER: TABS + SEARCH ONLY

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 3, 8, 5),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF19D66B),
            Color(0xFF008B45),
            Color(0xFF004D32),
          ],
        ),
      ),
      child: Row(
        children: [
          ...List.generate(topTabs.length, (index) {
            final selected = selectedTop == index;

            return Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    selectedTop = index;
                  });
                },
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFFB9FF75)
                        : Colors.white.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: selected ? white : Colors.white24,
                      width: 1,
                    ),
                  ),
                  child: Text(
                    topTabs[index],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: selected ? darkGreen : white,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            );
          }),
          const SizedBox(width: 5),
          IconButton(
            onPressed: _openSearch,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(
              minWidth: 38,
              minHeight: 38,
            ),
            icon: const Icon(
              Icons.search,
              color: white,
              size: 25,
            ),
          ),
        ],
      ),
    );
  }

  // MEDIUM SIZE BANNER

  Widget _buildBanner() {
    return Container(
      height: 125,
      margin: const EdgeInsets.fromLTRB(10, 9, 10, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFB9FF75),
          width: 1.5,
        ),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF00C853),
            Color(0xFF008B45),
            Color(0xFF004D32),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: mainGreen.withOpacity(0.22),
            blurRadius: 7,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            left: 10,
            top: 8,
            child: Icon(
              Icons.auto_awesome,
              size: 27,
              color: gold.withOpacity(0.8),
            ),
          ),
          Positioned(
            right: 10,
            top: 8,
            child: Icon(
              Icons.card_giftcard,
              size: 30,
              color: white.withOpacity(0.8),
            ),
          ),
          Positioned(
            left: 10,
            bottom: 7,
            child: Text(
              '🎁 💎',
              style: TextStyle(
                fontSize: 19,
                color: white.withOpacity(0.9),
              ),
            ),
          ),
          Positioned(
            right: 10,
            bottom: 7,
            child: const Text(
              '👑 💚',
              style: TextStyle(fontSize: 19),
            ),
          ),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Live Together',
                  style: TextStyle(
                    color: Color(0xFFFFF49A),
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                    shadows: [
                      Shadow(
                        color: Colors.black54,
                        blurRadius: 4,
                        offset: Offset(1, 2),
                      ),
                    ],
                  ),
                ),
                const Text(
                  'Be Happy',
                  style: TextStyle(
                    color: white,
                    fontSize: 27,
                    fontWeight: FontWeight.w900,
                    shadows: [
                      Shadow(
                        color: Colors.black54,
                        blurRadius: 4,
                        offset: Offset(1, 2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFB9FF75),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Text(
                    'FRESH LIVE',
                    style: TextStyle(
                      color: darkGreen,
                      fontWeight: FontWeight.w900,
                      fontSize: 9,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // THREE SMALL SPECIAL CARDS

  Widget _buildSpecialCards() {
    final items = [
      {
        'title': 'Invitation',
        'subtitle': 'Rewards',
        'icon': Icons.card_giftcard,
        'color1': const Color(0xFF13C978),
        'color2': const Color(0xFF005E37),
      },
      {
        'title': 'CP',
        'subtitle': 'Center',
        'icon': Icons.favorite,
        'color1': const Color(0xFFFFC928),
        'color2': const Color(0xFFCE8500),
      },
      {
        'title': 'Family',
        'subtitle': 'Rank',
        'icon': Icons.workspace_premium,
        'color1': const Color(0xFF00BFA5),
        'color2': const Color(0xFF00695C),
      },
    ];

    return SizedBox(
      height: 76,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];

          return GestureDetector(
            onTap: () {
              _showMessage(
                '${item['title']} পেজ এখনো তৈরি হয়নি।',
              );
            },
            child: Container(
              width: (MediaQuery.of(context).size.width - 32) / 3,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: const EdgeInsets.symmetric(horizontal: 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: const Color(0xFFB9FF75),
                  width: 1.2,
                ),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    item['color1'] as Color,
                    item['color2'] as Color,
                  ],
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    item['icon'] as IconData,
                    color: const Color(0xFFFFF49A),
                    size: 27,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['title'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: white,
                            fontWeight: FontWeight.w900,
                            fontSize: 11,
                          ),
                        ),
                        Text(
                          item['subtitle'] as String,
                          style: const TextStyle(
                            color: Color(0xFFD9FFD9),
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // MY ROOM AND POPULAR ROOMS

  Widget _buildHotRooms() {
    return Column(
      children: [
        _sectionTitle('My Room', Icons.home_rounded),
        SizedBox(
          height: 105,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 3),
            children: [
              GestureDetector(
                onTap: _openCreateRoom,
                child: SizedBox(
                  width: 77,
                  child: Column(
                    children: [
                      Container(
                        width: 59,
                        height: 59,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFFB9FF75),
                              Color(0xFF00C853),
                              Color(0xFF00A878),
                            ],
                          ),
                          border: Border.all(
                            color: white,
                            width: 2,
                          ),
                        ),
                        child: const Icon(
                          Icons.add,
                          color: white,
                          size: 32,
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
              ...rooms.map((room) {
                return GestureDetector(
                  onTap: () => _joinRoom(room),
                  child: SizedBox(
                    width: 78,
                    child: Column(
                      children: [
                        Container(
                          width: 61,
                          height: 61,
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [
                                Color(0xFFB9FF75),
                                Color(0xFF00C853),
                                Color(0xFF006B3B),
                              ],
                            ),
                          ),
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: room['color'] as Color,
                              border: Border.all(
                                color: white,
                                width: 1.5,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                room['emoji'] as String,
                                style: const TextStyle(fontSize: 28),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Text(
                            room['name'] as String,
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
                          '● Hot',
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
      padding: const EdgeInsets.fromLTRB(12, 7, 12, 0),
      child: Row(
        children: [
          Icon(icon, color: mainGreen, size: 18),
          const SizedBox(width: 5),
          Text(
            title,
            style: const TextStyle(
              color: darkGreen,
              fontWeight: FontWeight.w900,
              fontSize: 13,
            ),
          ),
          const Spacer(),
          const Text(
            'More  ›',
            style: TextStyle(
              color: mainGreen,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // COUNTRY FILTERS

  Widget _buildCountryList() {
    return Column(
      children: [
        _sectionTitle('Country Filter', Icons.public),
        SizedBox(
          height: 48,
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
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected
                        ? const Color(0xFFB9FF75)
                        : white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: selected
                          ? mainGreen
                          : const Color(0xFFD8EEDD),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    countries[index],
                    style: TextStyle(
                      color: selected ? darkGreen : Colors.black54,
                      fontSize: 11,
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

  // LIVE ROOM GRID

  Widget _buildRoomGrid() {
    final filteredRooms = visibleRooms;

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
        _sectionTitle('Live Room', Icons.play_circle_fill),
        GridView.builder(
          padding: const EdgeInsets.fromLTRB(9, 5, 9, 12),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: filteredRooms.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 8,
            mainAxisSpacing: 9,
            childAspectRatio: 0.76,
          ),
          itemBuilder: (context, index) {
            return _buildRoomCard(filteredRooms[index]);
          },
        ),
      ],
    );
  }

  // INDIVIDUAL ROOM CARD

  Widget _buildRoomCard(Map<String, dynamic> room) {
    return GestureDetector(
      onTap: () => _joinRoom(room),
      child: Container(
        decoration: BoxDecoration(
          color: white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFFD9F5E1),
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
                    Center(
                      child: Text(
                        room['emoji'] as String,
                        style: const TextStyle(fontSize: 57),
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
                                Color(0xFFB9FF75),
                                Color(0xFF19C967),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: white,
                              width: 1,
                            ),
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
                      height: 27,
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
                            fontSize: 10,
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

  // DISCOVER PAGE

  Widget _buildSimplePage(String title, IconData icon) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FBF6),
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

  // BOTTOM NAVIGATION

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
            color: Color(0xFFB9EBC8),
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
      padding: const EdgeInsets.only(top: 6, bottom: 5),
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
                      size: 23,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      items[index]['title'] as String,
                      style: TextStyle(
                        color: selected ? mainGreen : Colors.blueGrey,
                        fontSize: 10,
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

  // MESSAGE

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
