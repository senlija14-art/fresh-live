
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_theme.dart';
import '../../widgets/common_widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedTab = 0;
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _rooms = [];

  @override
  void initState() {
    super.initState();
    _loadRooms();
  }

  Future<void> _loadRooms() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await Supabase.instance.client
          .from('live_rooms')
          .select(
            'room_id, room_name, name, seat_count, category, '
            'is_private, viewer_count',
          );

      if (!mounted) return;

      setState(() {
        _rooms = List<Map<String, dynamic>>.from(result);
        _loading = false;
      });
    } on PostgrestException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'রুমের তথ্য লোড করা যায়নি।';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'FRESH LIVE',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loadRooms,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Search',
            onPressed: () {},
            icon: const Icon(Icons.search_rounded),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadRooms,
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Row(
              children: [
                _topTab('Hot', 0),
                _topTab('New', 1),
                _topTab('Following', 2),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    AppColors.deepPurple,
                    AppColors.purple,
                  ],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.gold),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'COINS SELLER LIST',
                    style: TextStyle(
                      color: AppColors.gold,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Fresh Live',
                    style: TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const AppSectionTitle(title: 'Live Rooms'),
            const SizedBox(height: 8),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(30),
                child: AppLoadingView(
                  message: 'লাইভ রুম লোড হচ্ছে...',
                ),
              )
            else if (_error != null)
              Column(
                children: [
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.error),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: _loadRooms,
                    child: const Text('আবার চেষ্টা করো'),
                  ),
                ],
              )
            else if (_rooms.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 42),
                child: Column(
                  children: [
                    Icon(
                      Icons.meeting_room_outlined,
                      size: 54,
                      color: AppColors.mutedText,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'এখন কোনো রুম পাওয়া যায়নি',
                      style: TextStyle(
                        color: AppColors.mutedText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              )
            else
              ..._rooms.map(_roomCard),
          ],
        ),
      ),
    );
  }

  Widget _topTab(String title, int index) {
    final selected = _selectedTab == index;

    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedTab = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected
                    ? AppColors.purple
                    : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: selected
                  ? AppColors.purple
                  : AppColors.mutedText,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }

  Widget _roomCard(Map<String, dynamic> room) {
    final name = (room['room_name'] ?? room['name'] ?? 'Live Room')
        .toString();
    final roomId = (room['room_id'] ?? '').toString();
    final seats = room['seat_count'] ?? 0;
    final viewers = room['viewer_count'] ?? 0;
    final category = (room['category'] ?? '').toString();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: AppColors.deepPurple,
          child: Icon(
            Icons.mic_rounded,
            color: AppColors.gold,
          ),
        ),
        title: Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          '$category  •  $seats seats  •  $viewers viewers',
        ),
        trailing: const Icon(
          Icons.chevron_right_rounded,
          color: AppColors.purple,
        ),
        onTap: roomId.isEmpty
            ? null
            : () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('রুমে প্রবেশের স্ক্রিন পরবর্তী ধাপে যুক্ত হবে।'),
                  ),
                );
              },
      ),
    );
  }
}
