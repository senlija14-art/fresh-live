import 'package:flutter/material.dart';

import '../messages/message_screen.dart';
import '../moments/moment_screen.dart';
import '../profile/profile_screen.dart';
import 'home_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 0;

  late final List<Widget> _screens = const [
    HomeScreen(),
    MomentScreen(),
    MessageScreen(),
    ProfileScreen(),
  ];

  void _selectTab(int index) {
    // Broadcast is visible but intentionally inactive for now.
    if (index == 2) return;
    setState(() => _selectedIndex = index);
  }

  int get _screenIndex {
    if (_selectedIndex <= 1) return _selectedIndex;
    return _selectedIndex - 1;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _screenIndex,
        children: _screens,
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          height: 55,
          padding: const EdgeInsets.fromLTRB(5, 4, 5, 5),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF3A004F),
                Color(0xFF1B002B),
              ],
            ),
            border: const Border(
              top: BorderSide(color: Color(0xFFFFD66B), width: 1.2),
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFFF1744).withOpacity(0.35),
                blurRadius: 13,
                spreadRadius: 1,
                offset: const Offset(0, -3),
              ),
            ],
          ),
          child: Row(
            children: [
              _navButton(
                index: 0,
                label: 'Rooms',
                icon: Icons.meeting_room_rounded,
              ),
              _navButton(
                index: 1,
                label: 'Moments',
                icon: Icons.play_circle_fill_rounded,
              ),
              _navButton(
                index: 2,
                label: 'Broadcast',
                icon: Icons.campaign_rounded,
                inactive: true,
              ),
              _navButton(
                index: 3,
                label: 'Message',
                icon: Icons.chat_bubble_rounded,
              ),
              _navButton(
                index: 4,
                label: 'Me',
                icon: Icons.person_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navButton({
    required int index,
    required String label,
    required IconData icon,
    bool inactive = false,
  }) {
    final selected = _selectedIndex == index;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: InkWell(
          borderRadius: BorderRadius.circular(13),
          onTap: () => _selectTab(index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            height: 43,
            padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: selected
                    ? const [
                        Color(0xFFFF5555),
                        Color(0xFFB00020),
                        Color(0xFF650014),
                      ]
                    : const [
                        Color(0xFFE52B45),
                        Color(0xFF8D001C),
                        Color(0xFF480013),
                      ],
              ),
              border: Border.all(
                color: selected
                    ? const Color(0xFFFFF0A6)
                    : const Color(0xFFFFC857),
                width: selected ? 1.5 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFF1744)
                      .withOpacity(selected ? 0.75 : 0.38),
                  blurRadius: selected ? 10 : 5,
                  spreadRadius: selected ? 1 : 0,
                ),
                const BoxShadow(
                  color: Color(0xFFFFD66B),
                  blurRadius: 2,
                  spreadRadius: -1,
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: selected ? 17 : 15,
                  color: inactive
                      ? const Color(0xFFFFDDA0).withOpacity(0.72)
                      : const Color(0xFFFFE8A3),
                  shadows: const [
                    Shadow(
                      color: Color(0xFFFFC34D),
                      blurRadius: 5,
                    ),
                  ],
                ),
                const SizedBox(height: 1),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.clip,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: label == 'Broadcast' ? 7 : 8,
                    height: 1,
                    fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                    shadows: const [
                      Shadow(
                        color: Color(0xFFFFB52E),
                        blurRadius: 3,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
