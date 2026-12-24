import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const Color bagDarkGreen = Color(0xFF001B12);
const Color bagGreen = Color(0xFF063323);
const Color bagBrightGreen = Color(0xFF20D99A);
const Color bagGold = Color(0xFFFFD45C);

class FrameInfo {
  final String id;
  final String name;
  final String subtitle;
  final List<Color> colors;
  final IconData symbol;

  const FrameInfo({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.colors,
    required this.symbol,
  });
}

const List<FrameInfo> vipFrames = [
  FrameInfo(id: 'royal_gold', name: 'Royal Gold', subtitle: 'Golden Royal Crown', colors: [Color(0xFFFFF1A8), Color(0xFFFFB300), Color(0xFFFFE58A)], symbol: Icons.workspace_premium),
  FrameInfo(id: 'diamond_ice', name: 'Diamond Ice', subtitle: 'Crystal Diamond', colors: [Color(0xFFE0FFFF), Color(0xFF2196F3), Color(0xFF80DEEA)], symbol: Icons.diamond),
  FrameInfo(id: 'dragon_king', name: 'Dragon King', subtitle: 'Legendary Dragon', colors: [Color(0xFFFFE082), Color(0xFFB71C1C), Color(0xFFFF9800)], symbol: Icons.local_fire_department),
  FrameInfo(id: 'black_vip', name: 'Black VIP', subtitle: 'Elite Royal Style', colors: [Color(0xFFEEEEEE), Color(0xFF424242), Color(0xFFFFD45C)], symbol: Icons.stars),
  FrameInfo(id: 'royal_wings', name: 'Royal Wings', subtitle: 'Heavenly Wings', colors: [Color(0xFFFFFFFF), Color(0xFF80CBC4), Color(0xFFFFE0B2)], symbol: Icons.auto_awesome),
  FrameInfo(id: 'golden_lion', name: 'Golden Lion', subtitle: 'King Of Power', colors: [Color(0xFFFFD180), Color(0xFFB77900), Color(0xFFFFE082)], symbol: Icons.military_tech),
  FrameInfo(id: 'crystal_heart', name: 'Crystal Heart', subtitle: 'Royal Love', colors: [Color(0xFFFF80AB), Color(0xFFC2185B), Color(0xFFFFD1DC)], symbol: Icons.favorite),
  FrameInfo(id: 'fire_phoenix', name: 'Fire Phoenix', subtitle: 'Fire Wings', colors: [Color(0xFFFFD180), Color(0xFFE65100), Color(0xFFFF5252)], symbol: Icons.local_fire_department),
  FrameInfo(id: 'blue_sapphire', name: 'Blue Sapphire', subtitle: 'Royal Blue Crystal', colors: [Color(0xFFB3E5FC), Color(0xFF1565C0), Color(0xFF80DEEA)], symbol: Icons.diamond),
  FrameInfo(id: 'pink_royal', name: 'Pink Royal', subtitle: 'Princess Edition', colors: [Color(0xFFF8BBD0), Color(0xFFC2185B), Color(0xFFFF80AB)], symbol: Icons.favorite),
  FrameInfo(id: 'emerald_king', name: 'Emerald King', subtitle: 'Green Royal Power', colors: [Color(0xFFA5D6A7), Color(0xFF087C49), Color(0xFF20D99A)], symbol: Icons.workspace_premium),
  FrameInfo(id: 'music_star', name: 'Music Star', subtitle: 'Music Legend', colors: [Color(0xFFE1BEE7), Color(0xFF651FFF), Color(0xFFE040FB)], symbol: Icons.music_note),
  FrameInfo(id: 'silver_crown', name: 'Silver Crown', subtitle: 'Royal Silver', colors: [Color(0xFFFFFFFF), Color(0xFF78909C), Color(0xFFCFD8DC)], symbol: Icons.workspace_premium),
  FrameInfo(id: 'galaxy_vip', name: 'Galaxy VIP', subtitle: 'Universe Royal', colors: [Color(0xFFE1BEE7), Color(0xFF311B92), Color(0xFF7C4DFF)], symbol: Icons.nightlight_round),
  FrameInfo(id: 'ice_queen', name: 'Ice Queen', subtitle: 'Frozen Crystal', colors: [Color(0xFFE1F5FE), Color(0xFF0288D1), Color(0xFFB3E5FC)], symbol: Icons.ac_unit),
];

FrameInfo? frameInfo(String id) {
  for (final frame in vipFrames) {
    if (frame.id == id) return frame;
  }
  return null;
}

class VipFrameAvatar extends StatelessWidget {
  final String frameId;
  final double size;
  final Widget child;

  const VipFrameAvatar({
    super.key,
    required this.frameId,
    required this.size,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final frame = frameInfo(frameId);
    if (frame == null) {
      return SizedBox(
        width: size,
        height: size,
        child: Container(
          padding: const EdgeInsets.all(3),
          decoration: const BoxDecoration(shape: BoxShape.circle, color: bagGold),
          child: ClipOval(child: child),
        ),
      );
    }

    return SizedBox(
      width: size + 24,
      height: size + 24,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size,
            height: size,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: SweepGradient(colors: [frame.colors[0], frame.colors[1], frame.colors[2], frame.colors[0]]),
              boxShadow: [BoxShadow(color: frame.colors[1].withOpacity(0.75), blurRadius: 14, spreadRadius: 2)],
            ),
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
              child: ClipOval(child: child),
            ),
          ),
          Positioned(
            top: 0,
            child: Container(
              width: 29,
              height: 29,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: frame.colors),
                border: Border.all(color: Colors.white, width: 1.5),
                boxShadow: [BoxShadow(color: frame.colors[1].withOpacity(.65), blurRadius: 8)],
              ),
              child: Icon(frame.symbol, size: 17, color: frame.colors[1].computeLuminance() < .35 ? Colors.white : Colors.black87),
            ),
          ),
          Positioned(
            bottom: 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: frame.colors),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white, width: 1),
              ),
              child: Text(frame.name.toUpperCase(), style: TextStyle(color: frame.colors[1].computeLuminance() < .35 ? Colors.white : Colors.black87, fontSize: 7, fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
    );
  }
}

class ItemBagScreen extends StatefulWidget {
  final String currentFrame;

  const ItemBagScreen({
    super.key,
    this.currentFrame = '',
  });

  @override
  State<ItemBagScreen> createState() => _ItemBagScreenState();
}

class _ItemBagScreenState extends State<ItemBagScreen> {
  late String selectedFrame;
  bool loading = true;
  bool saving = false;

  SupabaseClient get db => Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    selectedFrame = widget.currentFrame;
    _loadSelectedFrame();
  }

  Future<void> _loadSelectedFrame() async {
    final user = db.auth.currentUser;
    if (user == null) {
      if (mounted) setState(() => loading = false);
      return;
    }
    try {
      final row = await db.from('profiles').select('selected_frame').eq('user_id', user.id).maybeSingle();
      if (!mounted) return;
      setState(() {
        selectedFrame = (row?['selected_frame'] ?? widget.currentFrame).toString();
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      _message('ফ্রেমের তথ্য লোড হয়নি: $e');
    }
  }

  Future<void> _useFrame(String frameId) async {
    if (saving || selectedFrame == frameId) return;
    final user = db.auth.currentUser;
    if (user == null) {
      _message('ফ্রেম ব্যবহার করতে আগে লগইন করুন');
      return;
    }

    setState(() => saving = true);
    try {
      await db.from('profiles').update({'selected_frame': frameId}).eq('user_id', user.id);
      final check = await db.from('profiles').select('selected_frame').eq('user_id', user.id).single();
      final savedFrame = (check['selected_frame'] ?? '').toString();
      if (savedFrame != frameId) {
        throw Exception('ফ্রেমটি প্রোফাইলে সংরক্ষণ হয়নি');
      }
      if (!mounted) return;
      setState(() {
        selectedFrame = savedFrame;
        saving = false;
      });
      final frame = frameInfo(frameId);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${frame?.name ?? 'Frame'} প্রোফাইলে ব্যবহার করা হয়েছে'),
          backgroundColor: bagGreen,
        ),
      );
      Navigator.pop(context, savedFrame);
    } catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      _message('ফ্রেম ব্যবহার করা যায়নি: $e');
    }
  }

  Future<void> _removeFrame() async {
    if (saving || selectedFrame.isEmpty) return;
    final user = db.auth.currentUser;
    if (user == null) return;
    setState(() => saving = true);
    try {
      await db.from('profiles').update({'selected_frame': ''}).eq('user_id', user.id);
      if (!mounted) return;
      setState(() {
        selectedFrame = '';
        saving = false;
      });
      Navigator.pop(context, '');
    } catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      _message('ফ্রেম সরানো যায়নি: $e');
    }
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Widget _preview(FrameInfo frame) {
    return VipFrameAvatar(
      frameId: frame.id,
      size: 78,
      child: Container(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(colors: [Color(0xFF315C47), Color(0xFF10291D)]),
        ),
        child: const Icon(Icons.person, color: Colors.white, size: 46),
      ),
    );
  }

  Widget _frameCard(FrameInfo frame) {
    final active = selectedFrame == frame.id;
    return Container(
      padding: const EdgeInsets.fromLTRB(5, 10, 5, 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: active ? const [Color(0xFF155C3D), Color(0xFF082C1D)] : const [Color(0xFF153C2C), Color(0xFF092319)],
        ),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: active ? bagGold : frame.colors[1].withOpacity(.8), width: active ? 2 : 1),
        boxShadow: [BoxShadow(color: frame.colors[1].withOpacity(.16), blurRadius: 9, offset: const Offset(0, 3))],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _preview(frame),
          const SizedBox(height: 7),
          Text(frame.name, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12)),
          const SizedBox(height: 3),
          Text(frame.subtitle, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white60, fontSize: 9)),
          const SizedBox(height: 7),
          SizedBox(
            width: double.infinity,
            height: 31,
            child: ElevatedButton(
              onPressed: saving || active ? null : () => _useFrame(frame.id),
              style: ElevatedButton.styleFrom(
                backgroundColor: active ? const Color(0xFF087C49) : frame.colors[1],
                disabledBackgroundColor: const Color(0xFF087C49),
                foregroundColor: Colors.white,
                padding: EdgeInsets.zero,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
              ),
              child: Text(active ? 'USED ✓' : 'USE FRAME', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bagDarkGreen,
      appBar: AppBar(
        title: const Text('Item Bag', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
        backgroundColor: bagDarkGreen,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(onPressed: loading || saving ? null : _loadSelectedFrame, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: bagBrightGreen))
          : Column(
              children: [
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                  padding: const EdgeInsets.symmetric(vertical: 17, horizontal: 12),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF075C3A), Color(0xFF00301E), Color(0xFF087C49)]),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: bagGold, width: 1.3),
                    boxShadow: [BoxShadow(color: bagGold.withOpacity(.12), blurRadius: 15)],
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.workspace_premium, color: bagGold, size: 38),
                      const SizedBox(height: 7),
                      const Text('VIP FRAME COLLECTION', style: TextStyle(color: bagGold, fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: 1)),
                      const SizedBox(height: 5),
                      const Text('Choose and apply your profile frame', style: TextStyle(color: Colors.white70, fontSize: 11)),
                      const SizedBox(height: 10),
                      Text(
                        selectedFrame.isEmpty ? 'কোনো ফ্রেম ব্যবহার হচ্ছে না' : 'বর্তমানে: ${frameInfo(selectedFrame)?.name ?? selectedFrame}',
                        style: const TextStyle(color: bagBrightGreen, fontSize: 12, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
                  child: Row(
                    children: [
                      const Icon(Icons.diamond, color: bagGold, size: 19),
                      const SizedBox(width: 7),
                      const Text('Available Frames', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                      const Spacer(),
                      Text('${vipFrames.length} Frames', style: const TextStyle(color: bagBrightGreen, fontWeight: FontWeight.bold, fontSize: 12)),
                    ],
                  ),
                ),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.fromLTRB(11, 3, 11, 20),
                    itemCount: vipFrames.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 11,
                      crossAxisSpacing: 9,
                      childAspectRatio: .65,
                    ),
                    itemBuilder: (context, index) => _frameCard(vipFrames[index]),
                  ),
                ),
                if (selectedFrame.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                    child: SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: saving ? null : _removeFrame,
                        icon: const Icon(Icons.remove_circle_outline),
                        label: const Text('Remove Applied Frame'),
                        style: OutlinedButton.styleFrom(foregroundColor: bagGold, side: const BorderSide(color: bagGold)),
                      ),
                    ),
                  ),
                if (saving) const LinearProgressIndicator(color: bagBrightGreen, backgroundColor: bagGreen),
              ],
            ),
    );
  }
}
