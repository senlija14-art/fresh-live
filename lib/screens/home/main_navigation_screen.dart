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
    // Broadcast is intentionally inactive for now.
    if (index == 2) return;
    setState(() => _selectedIndex = index);
  }

  int get _screenIndex => _selectedIndex <= 1
      ? _selectedIndex
      : _selectedIndex - 1;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _screenIndex, children: _screens),
      bottomNavigationBar: NavigationBar(
        height: 66,
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        backgroundColor: const Color(0xFF25003D),
        indicatorColor: const Color(0xFF9D35D1),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.meeting_room_outlined),
            selectedIcon: Icon(Icons.meeting_room_rounded),
            label: 'Rooms',
          ),
          NavigationDestination(
            icon: Icon(Icons.dynamic_feed_outlined),
            selectedIcon: Icon(Icons.dynamic_feed_rounded),
            label: 'Moments',
          ),
          NavigationDestination(
            icon: Icon(Icons.campaign_outlined),
            selectedIcon: Icon(Icons.campaign_rounded),
            label: 'Broadcast',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline_rounded),
            selectedIcon: Icon(Icons.chat_bubble_rounded),
            label: 'Message',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Me',
          ),
        ],
      ),
    );
  }
}
