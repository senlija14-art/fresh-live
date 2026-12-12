
import 'package:flutter/material.dart';

import '../profile/profile_screen.dart';
import '../message/message_screen.dart';
import '../room/create_room_screen.dart';
import '../room/room_screen.dart';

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
          room['name']
              .toString()
              .toLowerCase()
              .contains(query) ||
          room['roomID']
              .toString()
              .toLowerCase()
              .contains(query);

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
              onPressed: () {
                Navigator.pop(dialogContext);
              },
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

  void _showMoreOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: darkGreen,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'More Options',
                  style: TextStyle(
                    color: brightGreen,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.search, color: brightGreen),
                title: const Text(
                  'Search Rooms',
                  style: TextStyle(color: white),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _openSearch();
                },
              ),
              ListTile(
                leading: const Icon(Icons.refresh, color: brightGreen),
                title: const Text(
                  'Reset Filters',
                  style: TextStyle(color: white),
                ),
                onTap: () {
                  setState(() {
                    selectedTop = 1;
                    selectedCountry = 0;
                    searchQuery = '';
                  });
                  Navigator.pop(sheetContext);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.info_outline,
                  color: brightGreen,
                ),
                title: const Text(
                  'About Fresh Live',
                  style: TextStyle(color: white),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _showMessage('Welcome to Fresh Live!');
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: lightGreen,
      body: IndexedStack(
        index: selectedBottom,
        children: [
          _buildHomePage(),
          _buildSimplePage('Game', Icons.sports_esports),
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
                  const SizedBox(height: 15),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // TOP HEADER

  Widget _buildHeader() {
    return Container(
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
      child: Stack(
        children: [
          Positioned(
            right: 12,
            top: 0,
            child: Icon(
              Icons.auto_awesome,
              size: 75,
              color: Colors.white.withOpacity(0.10),
            ),
          ),
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 5, 8, 0),
                child: Row(
                  children: [
                    const Icon(
                      Icons.graphic_eq,
                      color: white,
                      size: 30,
                    ),
                    const SizedBox(width: 7),
                    const Text(
                      'Fresh Live',
                      style: TextStyle(
                        color: white,
                        fontSize: 23,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: _openSearch,
                      icon: const Icon(
                        Icons.search,
                        color: white,
                        size: 25,
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        _showMessage(
                          'এখন কোনো নতুন নোটিফিকেশন নেই।',
                        );
                      },
                      icon: const Icon(
                        Icons.notifications_none,
                        color: white,
                        size: 25,
                      ),
                    ),
                    IconButton(
                      onPressed: _showMoreOptions,
                      icon: const Icon(
                        Icons.more_vert,
                        color: white,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 5, 12, 12),
                child: Row(
                  children: List.generate(topTabs.length, (index) {
                    final selected = selectedTop == index;

                    return Expanded(
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            selectedTop = index;
                          });
                        },
                        child: Container(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 5,
                          ),
                          padding: const EdgeInsets.symmetric(
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? const Color(0xFFB9FF75)
                                : Colors.white.withOpacity(0.13),
                            borderRadius: BorderRadius.circular(25),
                            border: Border.all(
                              color: selected
                                  ? Colors.white
                                  : Colors.white24,
                              width: 1.2,
                            ),
                            boxShadow: selected
                                ? [
                                    BoxShadow(
                                      color: brightGreen.withOpacity(0.4),
                                      blurRadius: 10,
                                    ),
                                  ]
                                : [],
                          ),
                          child: Text(
                            topTabs[index],
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: selected ? darkGreen : white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // INVITATION REWARDS BANNER

  Widget _buildBanner() {
    return Container(
      height: 155,
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: const Color(0xFFB9FF75),
          width: 2,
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
            color: mainGreen.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            left: 12,
            top: 8,
            child: Icon(
              Icons.auto_awesome,
              size: 38,
              color: gold.withOpacity(0.8),
            ),
          ),
          Positioned(
            right: 12,
            top: 10,
            child: Icon(
              Icons.card_giftcard,
              size: 40,
              color: white.withOpacity(0.8),
            ),
          ),
          Positioned(
            left: 12,
            bottom: 8,
            child: Text(
              '🎁 💎 👑',
              style: TextStyle(
                fontSize: 25,
                color: white.withOpacity(0.9),
              ),
            ),
          ),
          Positioned(
            right: 12,
            bottom: 8,
            child: const Text(
              '🎉 💚 🎁',
              style: TextStyle(fontSize: 25),
            ),
          ),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Invitation',
                  style: TextStyle(
                    color: Color(0xFFFFF49A),
                    fontSize: 33,
                    fontWeight: FontWeight.w900,
                    shadows: [
                      Shadow(
                        color: Colors.black54,
                        blurRadius: 5,
                        offset: Offset(2, 3),
                      ),
                    ],
                  ),
                ),
                const Text(
                  'Rewards',
                  style: TextStyle(
                    color: white,
                    fontSize: 37,
                    fontWeight: FontWeight.w900,
                    shadows: [
                      Shadow(
                        color: Colors.black54,
                        blurRadius: 6,
                        offset: Offset(2, 3),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 3),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 17,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFB9FF75),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'INVITE FRIENDS • GET REWARDS',
                    style: TextStyle(
                      color: darkGreen,
                      fontWeight: FontWeight.w900,
                      fontSize: 11,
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

  // THREE SPECIAL CARDS

  Widget _buildSpecialCards() {
    final items = [
      {
        'title': 'CP',
        'subtitle': 'Couple',
        'icon': Icons.favorite,
        'color1': const Color(0xFF13C978),
        'color2': const Color(0xFF005E37),
      },
      {
        'title': 'Family',
        'subtitle': 'Friends',
        'icon': Icons.people,
        'color1': const Color(0xFF00BFA5),
        'color2': const Color(0xFF00695C),
      },
      {
        'title': 'Rank',
        'subtitle': 'Rewards',
        'icon': Icons.workspace_premium,
        'color1': const Color(0xFF8BC34A),
        'color2': const Color(0xFF1B5E20),
      },
    ];

    return SizedBox(
      height: 112,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 9),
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
              width: (MediaQuery.of(context).size.width - 38) / 3,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(19),
                border: Border.all(
                  color: const Color(0xFFB9FF75),
                  width: 2,
                ),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    item['color1'] as Color,
                    item['color2'] as Color,
                  ],
                ),
                boxShadow: [
                  BoxShadow(
                    color: mainGreen.withOpacity(0.25),
                    blurRadius: 9,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 49,
                    height: 49,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: white.withOpacity(0.18),
                      border: Border.all(
                        color: white,
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      item['icon'] as IconData,
                      color: const Color(0xFFFFF49A),
                      size: 29,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    item['title'] as String,
                    style: const TextStyle(
                      color: white,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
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
          );
        },
      ),
    );
  }

  // MY ROOM AND POPULAR ROOMS

  Widget _buildHotRooms() {
    return SizedBox(
      height: 142,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 5),
        children: [
          GestureDetector(
            onTap: _openCreateRoom,
            child: SizedBox(
              width: 92,
              child: Column(
                children: [
                  Container(
                    width: 76,
                    height: 76,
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
                        width: 3,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: mainGreen.withOpacity(0.3),
                          blurRadius: 9,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.meeting_room,
                      color: white,
                      size: 36,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'My Room',
                    style: TextStyle(
                      color: darkGreen,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const Text(
                    'Create',
                    style: TextStyle(
                      color: mainGreen,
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
                width: 95,
                child: Column(
                  children: [
                    Container(
                      width: 78,
                      height: 78,
                      padding: const EdgeInsets.all(3),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFFB9FF75),
                            Color(0xFF00C853),
                            Color(0xFF006B3B),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: mainGreen.withOpacity(0.25),
                            blurRadius: 7,
                          ),
                        ],
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: room['color'] as Color,
                          border: Border.all(
                            color: white,
                            width: 2,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            room['emoji'] as String,
                            style: const TextStyle(fontSize: 34),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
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
                          fontSize: 11,
                        ),
                      ),
                    ),
                    const Text(
                      '● Hot',
                      style: TextStyle(
                        color: mainGreen,
                        fontSize: 11,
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
    );
  }

  // COUNTRY FILTERS

  Widget _buildCountryList() {
    return SizedBox(
      height: 62,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 8,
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
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected
                    ? const Color(0xFFB9FF75)
                    : white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected
                      ? mainGreen
                      : const Color(0xFFD8EEDD),
                  width: selected ? 1.5 : 1,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: mainGreen.withOpacity(0.12),
                          blurRadius: 6,
                        ),
                      ]
                    : [],
              ),
              child: Text(
                countries[index],
                style: TextStyle(
                  color: selected ? darkGreen : Colors.black54,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // LIVE ROOM GRID

  Widget _buildRoomGrid() {
    final filteredRooms = visibleRooms;

    if (filteredRooms.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(35),
        child: Column(
          children: [
            const Icon(
              Icons.meeting_room_outlined,
              color: mainGreen,
              size: 55,
            ),
            const SizedBox(height: 12),
            const Text(
              'কোনো রুম পাওয়া যায়নি',
              style: TextStyle(
                color: darkGreen,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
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

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 15),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: filteredRooms.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 12,
        childAspectRatio: 0.62,
      ),
      itemBuilder: (context, index) {
        return _buildRoomCard(filteredRooms[index]);
      },
    );
  }

  // INDIVIDUAL ROOM CARD

  Widget _buildRoomCard(Map<String, dynamic> room) {
    return GestureDetector(
      onTap: () => _joinRoom(room),
      child: Container(
        decoration: BoxDecoration(
          color: white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFFD9F5E1),
            width: 1.3,
          ),
          boxShadow: [
            BoxShadow(
              color: mainGreen.withOpacity(0.10),
              blurRadius: 8,
              offset: const Offset(0, 3),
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
                      right: 8,
                      top: 8,
                      child: Icon(
                        Icons.auto_awesome,
                        color: white.withOpacity(0.3),
                        size: 30,
                      ),
                    ),
                    Center(
                      child: Text(
                        room['emoji'] as String,
                        style: const TextStyle(fontSize: 78),
                      ),
                    ),
                    Positioned(
                      top: 9,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE53935),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Text(
                          '● LIVE',
                          style: TextStyle(
                            color: white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 9,
                      right: 7,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.remove_red_eye,
                              color: white,
                              size: 13,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              room['viewers'] as String,
                              style: const TextStyle(
                                color: white,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 8,
                      left: 0,
                      right: 0,
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                Color(0xFFB9FF75),
                                Color(0xFF19C967),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: white,
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            room['vip'] as String,
                            style: const TextStyle(
                              color: darkGreen,
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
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
                padding: const EdgeInsets.fromLTRB(8, 7, 8, 7),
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
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      room['country'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 10,
                      ),
                    ),
                    const Spacer(),
                    SizedBox(
                      width: double.infinity,
                      height: 32,
                      child: ElevatedButton(
                        onPressed: () => _joinRoom(room),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: mainGreen,
                          foregroundColor: white,
                          padding: EdgeInsets.zero,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: const Text(
                          'Join Room',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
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

  // GAME AND DISCOVER PAGES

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
            width: 1.5,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: mainGreen.withOpacity(0.12),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      padding: const EdgeInsets.only(top: 9, bottom: 9),
      child: SafeArea(
        top: false,
        child: Row(
          children: List.generate(items.length, (index) {
            final selected = selectedBottom == index;

            return Expanded(
              child: GestureDetector(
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
                      size: 27,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      items[index]['title'] as String,
                      style: TextStyle(
                        color: selected ? mainGreen : Colors.blueGrey,
                        fontSize: 11,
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
