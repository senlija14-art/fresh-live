
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../store/store_screen.dart';

class ItemBagScreen extends StatefulWidget {
  const ItemBagScreen({super.key});

  @override
  State<ItemBagScreen> createState() => _ItemBagScreenState();
}

class _ItemBagScreenState extends State<ItemBagScreen> {
  static const Color bg = Color(0xFF001A14);
  static const Color panel = Color(0xFF073326);
  static const Color gold = Color(0xFFFFD45C);
  static const Color green = Color(0xFF087B50);

  final SupabaseClient db = Supabase.instance.client;

  int selectedTab = 0;
  bool loading = true;
  bool saving = false;
  String selectedFrame = '';
  String? error;

  final List<_Category> categories = const [
    _Category('Frames', Icons.account_circle_rounded),
    _Category('VIP', Icons.workspace_premium_rounded),
    _Category('Vehicles', Icons.directions_car_rounded),
    _Category('Chat Bubble', Icons.chat_bubble_rounded),
  ];

  final List<_Frame> frames = const [
    _Frame('Royal Gold', 'royal_gold'),
    _Frame('Diamond Ice', 'diamond_ice'),
    _Frame('Dragon King', 'dragon_king'),
    _Frame('Black VIP', 'black_vip'),
    _Frame('Royal Wings', 'royal_wings'),
    _Frame('Golden Lion', 'golden_lion'),
    _Frame('Crystal Heart', 'crystal_heart'),
    _Frame('Fire Phoenix', 'fire_phoenix'),
    _Frame('Blue Sapphire', 'blue_sapphire'),
    _Frame('Pink Royal', 'pink_royal'),
    _Frame('Emerald King', 'emerald_king'),
    _Frame('Music Star', 'music_star'),
    _Frame('Silver Crown', 'silver_crown'),
    _Frame('Galaxy VIP', 'galaxy_vip'),
    _Frame('Ice Queen', 'ice_queen'),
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
      final result = await db
          .from('profiles')
          .select('selected_frame')
          .eq('id', user.id)
          .maybeSingle();

      if (!mounted) return;
      setState(() {
        selectedFrame = (result?['selected_frame'] ?? '').toString();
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

  Future<void> useFrame(String frame) async {
    final user = db.auth.currentUser;
    if (user == null || saving) return;

    setState(() => saving = true);

    try {
      await db
          .from('profiles')
          .update({'selected_frame': frame})
          .eq('id', user.id);

      if (!mounted) return;
      setState(() => selectedFrame = frame);
      message('Frame activated successfully.');
    } catch (e) {
      message('Could not activate frame: $e');
    } finally {
      if (mounted) setState(() => saving = false);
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
          .eq('id', user.id);

      if (!mounted) return;
      setState(() => selectedFrame = '');
      message('Frame removed.');
    } catch (e) {
      message('Could not remove frame: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  void message(String value) {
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
      MaterialPageRoute(builder: (_) => const StoreScreen()),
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
                border: Border.all(color: gold, width: 0.8),
              ),
              child: const Row(
                children: [
                  Icon(Icons.storefront_rounded,
                      color: gold, size: 15),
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
              onTap: () => setState(() => selectedTab = index),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(vertical: 5),
                decoration: BoxDecoration(
                  color: active
                      ? const Color(0xFF174A35)
                      : const Color(0xFF06271D),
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

  Widget frameCard(_Frame frame) {
    final active = selectedFrame == frame.id;

    return Container(
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: active ? gold : Colors.white24,
          width: active ? 1.5 : 0.7,
        ),
      ),
      padding: const EdgeInsets.all(7),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.access_time_rounded,
                color: gold,
                size: 11,
              ),
              const SizedBox(width: 3),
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
                  size: 14,
                ),
            ],
          ),
          const SizedBox(height: 5),
          Expanded(
            child: Image.asset(
              'assets/frames/${frame.id}.png',
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(
                Icons.workspace_premium_rounded,
                color: gold,
                size: 48,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            frame.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: gold,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 29,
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
                      'USED ✓  Remove',
                      style: TextStyle(fontSize: 9),
                    ),
                  )
                : FilledButton(
                    onPressed:
                        saving ? null : () => useFrame(frame.id),
                    style: FilledButton.styleFrom(
                      backgroundColor: green,
                      foregroundColor: gold,
                      padding: EdgeInsets.zero,
                    ),
                    child: const Text(
                      'USE',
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
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(9, 9, 9, 15),
      itemCount: frames.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 9,
        crossAxisSpacing: 9,
        childAspectRatio: 0.92,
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
          Icon(item.icon, color: gold, size: 35),
          const SizedBox(height: 8),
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
              padding: const EdgeInsets.symmetric(
                horizontal: 15,
                vertical: 5,
              ),
            ),
            child: const Text(
              'Open Store',
              style: TextStyle(fontSize: 11),
            ),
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
                  child: CircularProgressIndicator(color: gold),
                ),
              )
            else if (error != null)
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70),
                      ),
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
              )
            else
              Expanded(
                child: selectedTab == 0
                    ? framesView()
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

class _Frame {
  final String name;
  final String id;

  const _Frame(this.name, this.id);
}
