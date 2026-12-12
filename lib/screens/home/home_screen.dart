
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
  static const Color darkGreen = Color(0xFF003D25);
  static const Color mainGreen = Color(0xFF008B45);
  static const Color brightGreen = Color(0xFF19C967);
  static const Color gold = Color(0xFFFFD45C);
  static const Color darkGold = Color(0xFFB77A13);

  int selectedTop = 1;
  int selectedCountry = 0;
  int selectedBottom = 0;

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
      'color': Color(0xFF176B32),
      'seats': 12,
    },
    {
      'roomID': 'demo_room_2',
      'name': 'বন্ধুদের আড্ডা',
      'country': '🇧🇩 Bangladesh',
      'viewers': '96',
      'vip': 'SVIP2',
      'emoji': '🧑🏻',
      'color': Color(0xFF263D55),
      'seats': 12,
    },
    {
      'roomID': 'demo_room_3',
      'name': 'গানের আসর 🎵',
      'country': '🇧🇩 Bangladesh',
      'viewers': '74',
      'vip': 'SVIP1',
      'emoji': '👩🏻‍🎤',
      'color': Color(0xFF7939A5),
      'seats': 12,
    },
    {
      'roomID': 'demo_room_4',
      'name': 'খোলামেলা আড্ডা',
      'country': '🇧🇩 Bangladesh',
      'viewers': '62',
      'vip': 'SVIP3',
      'emoji': '🧑🏽',
      'color': Color(0xFF9B5726),
      'seats': 12,
    },
  ];

  Future<void> _openCreateRoom() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (context) => const CreateRoomScreen(),
      ),
    );

    if (!mounted || result == null) return;

    setState(() {
      rooms.insert(0, {
        'roomID': result['roomID'],
        'name': result['name'] as String,
        'country': '🇧🇩 Bangladesh',
        'viewers': '1',
        'vip': 'HOST',
        'emoji': '🎤',
        'color': const Color(0xFF008B45),
        'seats': result['seats'],
        'category': result['category'],
        'isPrivate': result['isPrivate'],
        'isHost': true,
      });
    });

    _showMessage('তোমার রুম তৈরি হয়েছে!');
  }

  void _joinRoom(Map<String, dynamic> room) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RoomScreen(
          roomName: room['name'] as String,
          roomID: room['roomID'] as String,
          seatCount: room['seats'] as int,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: darkGreen,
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

  Widget _buildHomePage() {
    return SafeArea(
      child: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  _buildCreateRoomButton(),
                  _buildBanner(),
                  _buildSpecialCards(),
                  _buildCountryList(),
                  _buildRoomGrid(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCreateRoomButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton.icon(
          onPressed: _openCreateRoom,
          icon: const Icon(Icons.add_circle),
          label: const Text(
            'Create Your Own Room',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: gold,
            foregroundColor: darkGreen,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF004D2C),
            Color(0xFF002A1A),
          ],
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.mic, color: gold, size: 35),
              const SizedBox(width: 7),
              const Text(
                'Fresh ',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Text(
                'Live',
                style: TextStyle(
                  color: brightGreen,
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => _showMessage('Search'),
                icon: const Icon(Icons.search, color: Colors.white),
              ),
              IconButton(
                onPressed: () => _showMessage('Notifications'),
                icon: const Icon(
                  Icons.notifications_none,
                  color: Colors.white,
                ),
              ),
              IconButton(
                onPressed: () => _showMessage('More Options'),
                icon: const Icon(Icons.more_vert, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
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
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: selected
                          ? mainGreen
                          : Colors.white.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(
                        color: selected ? gold : Colors.transparent,
                      ),
                    ),
                    child: Text(
                      topTabs[index],
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildBanner() {
    return Container(
      height: 155,
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: gold, width: 2),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF07572B),
            Color(0xFF002A18),
            Color(0xFF0C7C3D),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: gold.withOpacity(0.25),
            blurRadius: 12,
          ),
        ],
      ),
      child: Stack(
        children: [
          const Positioned(
            left: 12,
            bottom: 12,
            child: Text('👑 💰 🎁', style: TextStyle(fontSize: 32)),
          ),
          const Positioned(
            right: 12,
            bottom: 12,
            child: Text('🎮 💎 🎁', style: TextStyle(fontSize: 32)),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    '✨ INVITE FRIENDS ✨',
                    style: TextStyle(
                      color: gold,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'GET MORE COINS REWARD!',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: gold,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      '5% DEPOSIT BONUS',
                      style: TextStyle(
                        color: darkGreen,
                        fontWeight: FontWeight.bold,
                      ),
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

  Widget _buildSpecialCards() {
    final items = [
      {
        'title': 'CP',
        'icon': Icons.favorite,
        'color': Color(0xFF8C4A19),
      },
      {
        'title': 'Family',
        'icon': Icons.people,
        'color': Color(0xFF673B8C),
      },
      {
        'title': 'Rank',
        'icon': Icons.workspace_premium,
        'color': Color(0xFF245B9B),
      },
    ];

    return SizedBox(
      height: 85,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];

          return GestureDetector(
            onTap: () => _showMessage(item['title'] as String),
            child: Container(
              width: (MediaQuery.of(context).size.width - 40) / 3,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: gold, width: 2),
                gradient: LinearGradient(
                  colors: [
                    item['color'] as Color,
                    darkGreen,
                  ],
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    item['icon'] as IconData,
                    color: gold,
                    size: 28,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item['title'] as String,
                    style: const TextStyle(
                      color: gold,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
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

  Widget _buildCountryList() {
    return SizedBox(
      height: 62,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 9,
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
              padding: const EdgeInsets.symmetric(horizontal: 17),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? brightGreen : const Color(0xFF075B39),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(
                  color: selected ? gold : Colors.white24,
                ),
              ),
              child: Text(
                countries[index],
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildRoomGrid() {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 15),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: rooms.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 9,
        mainAxisSpacing: 12,
        childAspectRatio: 0.57,
      ),
      itemBuilder: (context, index) {
        return _buildRoomCard(rooms[index]);
      },
    );
  }

  Widget _buildRoomCard(Map<String, dynamic> room) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFF8E8),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: gold, width: 2),
        boxShadow: [
          BoxShadow(
            color: gold.withOpacity(0.25),
            blurRadius: 8,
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
                  Center(
                    child: Text(
                      room['emoji'] as String,
                      style: const TextStyle(fontSize: 85),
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
                        color: Colors.red,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        '● LIVE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 9,
                    right: 7,
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.remove_red_eye,
                            color: Colors.white,
                            size: 13,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            room['viewers'] as String,
                            style: const TextStyle(
                              color: Colors.white,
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
                          horizontal: 18,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [gold, darkGold],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.white),
                        ),
                        child: Text(
                          room['vip'] as String,
                          style: const TextStyle(
                            color: darkGreen,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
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
              padding: const EdgeInsets.fromLTRB(7, 7, 7, 5),
              child: Column(
                children: [
                  Text(
                    room['name'] as String,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.black87,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    room['country'] as String,
                    style: const TextStyle(
                      color: Colors.black87,
                      fontSize: 11,
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    height: 35,
                    child: ElevatedButton(
                      onPressed: () => _joinRoom(room),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: mainGreen,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.zero,
                      ),
                      child: const Text(
                        'Join',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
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

  Widget _buildSimplePage(String title, IconData icon) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FBF6),
      appBar: AppBar(
        title: Text(title),
        backgroundColor: darkGreen,
        foregroundColor: Colors.white,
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
      {'icon': Icons.home, 'title': 'Home'},
      {'icon': Icons.sports_esports, 'title': 'Game'},
      {'icon': Icons.explore, 'title': 'Discover'},
      {'icon': Icons.chat_bubble, 'title': 'Message'},
      {'icon': Icons.person, 'title': 'Profile'},
    ];

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF002F1D),
        border: Border(
          top: BorderSide(color: gold, width: 1.5),
        ),
      ),
      padding: const EdgeInsets.only(top: 9, bottom: 8),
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
                    color: selected ? gold : Colors.white70,
                    size: 25,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    items[index]['title'] as String,
                    style: TextStyle(
                      color: selected ? gold : Colors.white70,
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
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
