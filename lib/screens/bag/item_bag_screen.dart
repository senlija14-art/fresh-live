import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../store/store_screen.dart';

class ItemBagScreen extends StatefulWidget {
  const ItemBagScreen({super.key});

  @override
  State<ItemBagScreen> createState() => _ItemBagScreenState();
}

class _ItemBagScreenState extends State<ItemBagScreen> {
  static const Color _background = Color(0xFF001A14);
  static const Color _panel = Color(0xFF06291F);
  static const Color _gold = Color(0xFFE8D36C);
  static const Color _brightGold = Color(0xFFFFE978);
  static const Color _green = Color(0xFF087B50);

  static const List<_BagCategory> _categories = [
    _BagCategory('Cars', Icons.directions_car_filled_rounded),
    _BagCategory('Frames', Icons.account_circle_rounded),
    _BagCategory('Bubble', Icons.chat_bubble_rounded),
    _BagCategory('Theme', Icons.mosque_rounded),
    _BagCategory('VIP', Icons.workspace_premium_rounded),
  ];

  static const List<String> _frames = [
    'Royal Queen',
    'Diamond Star',
    'Golden Dragon',
    'Angel Princess',
    'Love Infinity',
    'Phoenix Queen',
    'Galaxy Emperor',
    'Ice Princess',
    'Neon Legend',
  ];

  final SupabaseClient _client = Supabase.instance.client;

  int _selectedCategory = 0;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  String _selectedFrame = '';
  String _publicId = '';
  String _displayName = 'Fresh Live User';

  @override
  void initState() {
    super.initState();
    _loadBag();
  }

  Future<void> _loadBag() async {
    final user = _client.auth.currentUser;

    if (user == null) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Please login again.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final profile = await _client
          .from('profiles')
          .select('selected_frame, display_name')
          .eq('id', user.id)
          .maybeSingle();

      String publicId = '';

      try {
        final idResult = await _client
            .from('user_public_ids')
            .select('public_id')
            .eq('user_id', user.id)
            .maybeSingle();

        publicId = (idResult?['public_id'] ?? '').toString();
      } catch (_) {
        publicId = '';
      }

      if (!mounted) return;

      setState(() {
        _selectedFrame = (profile?['selected_frame'] ?? '').toString();
        _displayName =
            (profile?['display_name'] ?? 'Fresh Live User').toString();
        _publicId = publicId;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _useFrame(String frame) async {
    final user = _client.auth.currentUser;
    if (user == null || _saving) return;

    setState(() => _saving = true);

    try {
      await _client
          .from('profiles')
          .update({'selected_frame': frame})
          .eq('id', user.id);

      if (!mounted) return;

      setState(() => _selectedFrame = frame);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$frame is now active.')),
      );
    } catch (e) {
      if (!mounted) return;
      _showMessage('Could not use this frame: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _openStore() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const StoreScreen()),
    );
  }

  void _showMessage(String message) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF073326),
        title: const Text(
          'Backpack',
          style: TextStyle(color: _brightGold),
        ),
        content: Text(
          message,
          style: const TextStyle(color: Colors.white),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(
              'OK',
              style: TextStyle(color: _brightGold),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _sendItem(String itemName) async {
    final controller = TextEditingController();

    final recipient = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF073326),
        title: Text(
          'Send $itemName',
          style: const TextStyle(color: _brightGold),
        ),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'Receiver Public ID',
            labelStyle: const TextStyle(color: Colors.white70),
            enabledBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: _gold),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: _brightGold),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, controller.text.trim()),
            child: const Text('Continue'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (recipient == null || recipient.isEmpty) return;

    _showMessage(
      'The item transfer service is not connected yet. No item has been sent. '
      'Receiver ID: $recipient',
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.maybePop(context),
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
              size: 23,
            ),
          ),
          const Expanded(
            child: Text(
              'Backpack',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          InkWell(
            onTap: _openStore,
            borderRadius: BorderRadius.circular(22),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 13,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0B754E), Color(0xFF003B2B)],
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: _gold, width: 1.2),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.storefront_rounded,
                    color: _brightGold,
                    size: 18,
                  ),
                  SizedBox(width: 5),
                  Text(
                    'Store',
                    style: TextStyle(
                      color: _brightGold,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 3),
        ],
      ),
    );
  }

  Widget _categoryBar() {
    return SizedBox(
      height: 137,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        scrollDirection: Axis.horizontal,
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final category = _categories[index];
          final selected = index == _selectedCategory;

          return GestureDetector(
            onTap: () => setState(() => _selectedCategory = index),
            child: SizedBox(
              width: 91,
              child: Column(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    height: 91,
                    width: 91,
                    decoration: BoxDecoration(
                      color: selected
                          ? const Color(0xFF123E2E)
                          : const Color(0xFF0B3025),
                      borderRadius: BorderRadius.circular(19),
                      border: Border.all(
                        color: selected ? _brightGold : Colors.white12,
                        width: selected ? 1.8 : 1,
                      ),
                      boxShadow: selected
                          ? [
                              BoxShadow(
                                color: _gold.withOpacity(0.17),
                                blurRadius: 13,
                              ),
                            ]
                          : const [],
                    ),
                    child: Icon(
                      category.icon,
                      color: selected ? _brightGold : const Color(0xFFB6A66A),
                      size: 49,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    category.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? _brightGold : Colors.white60,
                      fontWeight:
                          selected ? FontWeight.w800 : FontWeight.w600,
                      fontSize: 14,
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

  Widget _frameCard(String frame, int index) {
    final active = _selectedFrame == frame;
    final icons = [
      Icons.workspace_premium_rounded,
      Icons.diamond_rounded,
      Icons.local_fire_department_rounded,
      Icons.auto_awesome_rounded,
      Icons.favorite_rounded,
      Icons.emoji_events_rounded,
      Icons.stars_rounded,
      Icons.ac_unit_rounded,
      Icons.bolt_rounded,
    ];

    return Container(
      width: 166,
      height: 228,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF03271D),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: active ? _brightGold : _gold,
          width: active ? 2 : 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: _gold.withOpacity(active ? 0.16 : 0.07),
            blurRadius: 12,
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.access_time_rounded,
                color: _gold,
                size: 15,
              ),
              const SizedBox(width: 5),
              const Expanded(
                child: Text(
                  'Permanent',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                ),
              ),
              if (active)
                const Icon(
                  Icons.check_circle,
                  color: _brightGold,
                  size: 18,
                ),
            ],
          ),
          const Spacer(),
          Container(
            height: 91,
            width: 91,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(
                colors: [
                  Color(0xFF245A40),
                  Color(0xFF06271C),
                ],
              ),
              border: Border.all(color: _gold, width: 1.3),
            ),
            child: Icon(
              icons[index % icons.length],
              color: _brightGold,
              size: 57,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            frame,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _brightGold,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _sendItem(frame),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: _gold, width: 1.2),
                    foregroundColor: _brightGold,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                  ),
                  child: const Text(
                    'Send',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed:
                      _saving || active ? null : () => _useFrame(frame),
                  style: FilledButton.styleFrom(
                    backgroundColor: _green,
                    foregroundColor: _brightGold,
                    disabledBackgroundColor: const Color(0xFF315C42),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    side: const BorderSide(color: _gold, width: 1.2),
                  ),
                  child: Text(
                    active ? 'Using' : 'Use',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _framesView() {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(14, 20, 14, 25),
      itemCount: _frames.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 13,
        crossAxisSpacing: 13,
        childAspectRatio: 0.73,
      ),
      itemBuilder: (context, index) => _frameCard(_frames[index], index),
    );
  }

  Widget _emptyCategory() {
    final category = _categories[_selectedCategory].name;
    final icon = _categories[_selectedCategory].icon;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: _gold, size: 65),
            const SizedBox(height: 14),
            Text(
              '$category Items',
              style: const TextStyle(
                color: _brightGold,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'No items are available in this category yet.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white60),
            ),
            const SizedBox(height: 15),
            OutlinedButton(
              onPressed: _openStore,
              style: OutlinedButton.styleFrom(
                foregroundColor: _brightGold,
                side: const BorderSide(color: _gold),
              ),
              child: const Text('Open Store'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content() {
    if (_selectedCategory == 1) return _framesView();
    return _emptyCategory();
  }

  Widget _errorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: _brightGold,
              size: 43,
            ),
            const SizedBox(height: 12),
            Text(
              _error ?? 'Unable to load Backpack.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _loadBag,
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF092C20),
              Color(0xFF001A14),
              Color(0xFF00140F),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _header(),
              _categoryBar(),
              if (_loading)
                const Expanded(
                  child: Center(
                    child: CircularProgressIndicator(color: _brightGold),
                  ),
                )
              else if (_error != null)
                Expanded(child: _errorView())
              else
                Expanded(child: _content()),
            ],
          ),
        ),
      ),
    );
  }
}

class _BagCategory {
  final String name;
  final IconData icon;

  const _BagCategory(this.name, this.icon);
}
