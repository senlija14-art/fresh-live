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
          .eq('user_id', user.id)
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
          .eq('user_id', user.id);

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
          .eq('user_id', user.id);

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

  Widget frameArtwork(_Frame frame) {
    final index = frames.indexOf(frame);
    const palettes = <List<Color>>[
      [Color(0xFFFFD45C), Color(0xFF9B5B08)],
      [Color(0xFFB8F3FF), Color(0xFF347DCE)],
      [Color(0xFFFFA34A), Color(0xFF8A1D12)],
      [Color(0xFFB7A6D9), Color(0xFF292039)],
      [Color(0xFFFFD45C), Color(0xFF9B2D75)],
      [Color(0xFFFFE27A), Color(0xFF8A4B12)],
      [Color(0xFFFFB9E6), Color(0xFF8A3D9E)],
      [Color(0xFFFF7A3D), Color(0xFF8D1724)],
      [Color(0xFF9BE7FF), Color(0xFF174C9A)],
      [Color(0xFFFFA8D2), Color(0xFF9D245D)],
      [Color(0xFF6BEBB0), Color(0xFF075B42)],
      [Color(0xFFFFE58A), Color(0xFF8D4C9F)],
      [Color(0xFFE7E7F2), Color(0xFF656B85)],
      [Color(0xFFB99BFF), Color(0xFF3A167C)],
      [Color(0xFFB5F4FF), Color(0xFF5B3EAA)],
    ];
    final colors = palettes[index % palettes.length];

    return Center(
      child: AspectRatio(
        aspectRatio: 1,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: colors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: colors.first.withOpacity(0.45),
                    blurRadius: 14,
                    spreadRadius: 2,
                  ),
                ],
              ),
              padding: const EdgeInsets.all(5),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF071D18),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.85),
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  Icons.person_rounded,
                  size: 49,
                  color: colors.first,
                ),
              ),
            ),
            Positioned(
              top: 3,
              child: Icon(
                Icons.auto_awesome,
                size: 19,
                color: colors.first,
              ),
            ),
            Positioned(
              bottom: 3,
              right: 8,
              child: Icon(
                Icons.auto_awesome,
                size: 15,
                color: colors.first,
              ),
            ),
            Positioned(
              bottom: 3,
              left: 8,
              child: Icon(
                Icons.auto_awesome,
                size: 15,
                color: colors.first,
              ),
            ),
          ],
        ),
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
            child: frameArtwork(frame),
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
