
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../store/store_screen.dart';

class ItemBagScreen extends StatefulWidget {
  const ItemBagScreen({super.key});

  @override
  State<ItemBagScreen> createState() => _ItemBagScreenState();
}

class _ItemBagScreenState extends State<ItemBagScreen> {
  static const Color bg = Color(0xFF180027);
  static const Color panel = Color(0xFF34204C);
  static const Color gold = Color(0xFFFFD45C);
  static const Color purple = Color(0xFF7133A0);

  final SupabaseClient db = Supabase.instance.client;

  int selectedTab = 0;
  bool loading = true;
  bool saving = false;
  String selectedFrame = '';
  String? error;

  List<Map<String, dynamic>> frames = [];

  final List<_Category> categories = const [
    _Category('Frames', Icons.account_circle_rounded),
    _Category('VIP', Icons.workspace_premium_rounded),
    _Category('Vehicles', Icons.directions_car_rounded),
    _Category('Chat Bubble', Icons.chat_bubble_rounded),
  ];

  @override
  void initState() {
    super.initState();
    loadBag();
  }

  Future<void> loadBag() async {
    final user = db.auth.currentUser;

    if (user == null) {
      setState(() {
        loading = false;
        error = 'Please login again.';
      });
      return;
    }

    setState(() {
      loading = true;
      error = null;
    });

    try {
      final results = await Future.wait([
        db
            .from('profiles')
            .select('selected_frame')
            .eq('user_id', user.id)
            .maybeSingle(),
        db
            .from('profile_frames')
            .select('id,name,image_url,is_active')
            .eq('is_active', true)
            .order('created_at', ascending: false),
      ]);

      final profileData =
          results[0] as Map<String, dynamic>?;

      final frameData =
          results[1] as List<dynamic>;

      if (!mounted) return;

      setState(() {
        selectedFrame =
            (profileData?['selected_frame'] ?? '').toString();

        frames = frameData
            .map((item) => Map<String, dynamic>.from(item))
            .toList();

        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  Future<void> useFrame(Map<String, dynamic> frame) async {
    final user = db.auth.currentUser;

    if (user == null || saving) return;

    setState(() => saving = true);

    try {
      final frameId = frame['id'].toString();

      await db
          .from('profiles')
          .update({'selected_frame': frameId})
          .eq('user_id', user.id);

      if (!mounted) return;

      setState(() {
        selectedFrame = frameId;
        saving = false;
      });

      message('Profile frame activated successfully.');
    } catch (e) {
      if (!mounted) return;

      setState(() => saving = false);
      message('Could not activate frame: $e');
    }
  }

  Future<void> removeFrame() async {
    final user = db.auth.currentUser;

    if (user == null || saving) return;

    setState(() => saving = true);

    try {
      await db
          .from('profiles')
          .update({'selected_frame': null})
          .eq('user_id', user.id);

      if (!mounted) return;

      setState(() {
        selectedFrame = '';
        saving = false;
      });

      message('Profile frame removed.');
    } catch (e) {
      if (!mounted) return;

      setState(() => saving = false);
      message('Could not remove frame: $e');
    }
  }

  void message(String value) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(value),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void openStore() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const StoreScreen(),
      ),
    );
  }

  Widget header() {
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          IconButton(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(
              minWidth: 34,
              minHeight: 34,
            ),
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
              size: 17,
            ),
          ),
          const Expanded(
            child: Text(
              'Item Bag',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          InkWell(
            onTap: openStore,
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 9,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: panel,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: gold),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.storefront_rounded,
                    color: gold,
                    size: 15,
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Store',
                    style: TextStyle(
                      color: gold,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 5),
        ],
      ),
    );
  }

  Widget categoryBar() {
    return SizedBox(
      height: 76,
      child: Row(
        children: List.generate(categories.length, (index) {
          final item = categories[index];
          final active = selectedTab == index;

          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() => selectedTab = index);
              },
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(vertical: 5),
                decoration: BoxDecoration(
                  color: active
                      ? const Color(0xFF573077)
                      : const Color(0xFF29143B),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: active ? gold : Colors.white12,
                    width: active ? 1.2 : 0.7,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      item.icon,
                      size: 23,
                      color: active ? gold : Colors.white70,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: active ? gold : Colors.white70,
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                      ),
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

  Widget frameCard(Map<String, dynamic> frame) {
    final frameId = frame['id'].toString();
    final name = frame['name'].toString();
    final imageUrl = frame['image_url'].toString();
    final active = selectedFrame == frameId;

    return Container(
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: active ? gold : Colors.white24,
          width: active ? 1.6 : 0.8,
        ),
        boxShadow: active
            ? [
                BoxShadow(
                  color: gold.withOpacity(0.20),
                  blurRadius: 12,
                ),
              ]
            : [],
      ),
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome,
                color: gold,
                size: 13,
              ),
              const SizedBox(width: 4),
              const Expanded(
                child: Text(
                  'Permanent',
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: 9,
                  ),
                ),
              ),
              if (active)
                const Icon(
                  Icons.check_circle,
                  color: gold,
                  size: 16,
                ),
            ],
          ),
          const SizedBox(height: 7),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF7133A0),
                    Color(0xFF210039),
                  ],
                ),
              ),
              padding: const EdgeInsets.all(5),
              child: Image.network(
                imageUrl,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) {
                  return const Icon(
                    Icons.image_not_supported,
                    color: gold,
                    size: 40,
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: gold,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 7),
          SizedBox(
            height: 31,
            width: double.infinity,
            child: active
                ? OutlinedButton(
                    onPressed: saving ? null : removeFrame,
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      side: const BorderSide(color: gold),
                      foregroundColor: gold,
                    ),
                    child: const Text(
                      'USED ✓  REMOVE',
                      style: TextStyle(fontSize: 9),
                    ),
                  )
                : FilledButton(
                    onPressed: saving
                        ? null
                        : () => useFrame(frame),
                    style: FilledButton.styleFrom(
                      backgroundColor: purple,
                      foregroundColor: gold,
                      padding: EdgeInsets.zero,
                    ),
                    child: const Text(
                      'USE FRAME',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget framesView() {
    if (frames.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.auto_awesome,
                color: gold,
                size: 42,
              ),
              const SizedBox(height: 12),
              const Text(
                'No Profile Frames Available',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: gold,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'New frames will appear here when the owner activates them.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 11,
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: loadBag,
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: gold,
                  side: const BorderSide(color: gold),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(9, 9, 9, 15),
      itemCount: frames.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 9,
        crossAxisSpacing: 9,
        childAspectRatio: 0.88,
      ),
      itemBuilder: (_, index) => frameCard(frames[index]),
    );
  }

  Widget emptyView() {
    final item = categories[selectedTab];

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(item.icon, color: gold, size: 38),
          const SizedBox(height: 9),
          Text(
            '${item.name} Items',
            style: const TextStyle(
              color: gold,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'No items available yet.',
            style: TextStyle(
              color: Colors.white60,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: openStore,
            style: OutlinedButton.styleFrom(
              foregroundColor: gold,
              side: const BorderSide(color: gold),
            ),
            child: const Text('Open Store'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          children: [
            header(),
            categoryBar(),
            if (loading)
              const Expanded(
                child: Center(
                  child: CircularProgressIndicator(
                    color: gold,
                  ),
                ),
              )
            else if (error != null)
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: loadBag,
                          child: const Text(
                            'Try Again',
                            style: TextStyle(color: gold),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              Expanded(
                child: selectedTab == 0
                    ? RefreshIndicator(
                        color: gold,
                        onRefresh: loadBag,
                        child: frames.isEmpty
                            ? ListView(
                                physics:
                                    const AlwaysScrollableScrollPhysics(),
                                children: [
                                  SizedBox(
                                    height: 420,
                                    child: framesView(),
                                  ),
                                ],
                              )
                            : framesView(),
                      )
                    : emptyView(),
              ),
          ],
        ),
      ),
    );
  }
}

class _Category {
  final String name;
  final IconData icon;

  const _Category(this.name, this.icon);
}
