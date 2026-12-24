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
  const FrameInfo({required this.id, required this.name, required this.subtitle, required this.colors, required this.symbol});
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
  const VipFrameAvatar({super.key, required this.frameId, required this.size, required this.child});

  @override
  Widget build(BuildContext context) {
    final f = frameInfo(frameId);
    if (f == null) {
      return SizedBox(width: size, height: size, child: Container(padding: const EdgeInsets.all(3), decoration: const BoxDecoration(shape: BoxShape.circle, color: bagGold), child: ClipOval(child: child)));
    }
    return SizedBox(
      width: size + 24,
      height: size + 24,
      child: Stack(alignment: Alignment.center, children: [
        Container(
          width: size,
          height: size,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(shape: BoxShape.circle, gradient: SweepGradient(colors: [f.colors[0], f.colors[1], f.colors[2], f.colors[0]]), boxShadow: [BoxShadow(color: f.colors[1].withOpacity(.65), blurRadius: 14, spreadRadius: 2)]),
          child: Container(padding: const EdgeInsets.all(3), decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white), child: ClipOval(child: child)),
        ),
        Positioned(top: 0, child: Container(width: 29, height: 29, decoration: BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: f.colors), border: Border.all(color: Colors.white, width: 1.5)), child: Icon(f.symbol, size: 17, color: f.colors[1].computeLuminance() < .35 ? Colors.white : Colors.black87))),
        Positioned(bottom: 1, child: Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3), decoration: BoxDecoration(gradient: LinearGradient(colors: f.colors), borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white)), child: Text(f.name.toUpperCase(), style: TextStyle(color: f.colors[1].computeLuminance() < .35 ? Colors.white : Colors.black87, fontSize: 7, fontWeight: FontWeight.w900)))),
      ]),
    );
  }
}

class ItemBagScreen extends StatefulWidget {
  final String currentFrame;
  const ItemBagScreen({super.key, this.currentFrame = ''});
  @override
  State<ItemBagScreen> createState() => _ItemBagScreenState();
}

class _ItemBagScreenState extends State<ItemBagScreen> {
  static const tabs = ['Frames', 'VIP', 'Vehicles', 'Chat Bubble', 'Themes'];
  late String selectedFrame;
  late String pendingFrame;
  int tab = 0;
  bool loading = true;
  bool saving = false;
  SupabaseClient get db => Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    selectedFrame = widget.currentFrame;
    pendingFrame = widget.currentFrame;
    _loadFrame();
  }

  Future<void> _loadFrame() async {
    final user = db.auth.currentUser;
    if (user == null) {
      if (mounted) setState(() => loading = false);
      return;
    }
    try {
      final row = await db.from('profiles').select('selected_frame').eq('user_id', user.id).maybeSingle();
      if (!mounted) return;
      final value = (row?['selected_frame'] ?? widget.currentFrame).toString();
      setState(() { selectedFrame = value; pendingFrame = value; loading = false; });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      _message('ফ্রেমের তথ্য লোড হয়নি: $e');
    }
  }

  Future<void> _applyFrame() async {
    if (saving || pendingFrame.isEmpty || pendingFrame == selectedFrame) return;
    final user = db.auth.currentUser;
    if (user == null) { _message('ফ্রেম ব্যবহার করতে আগে লগইন করুন'); return; }
    setState(() => saving = true);
    try {
      await db.from('profiles').update({'selected_frame': pendingFrame}).eq('user_id', user.id);
      final row = await db.from('profiles').select('selected_frame').eq('user_id', user.id).single();
      final saved = (row['selected_frame'] ?? '').toString();
      if (saved != pendingFrame) throw Exception('ফ্রেমটি সংরক্ষণ হয়নি');
      if (!mounted) return;
      setState(() { selectedFrame = saved; saving = false; });
      _message('${frameInfo(saved)?.name ?? 'Frame'} ব্যবহার করা হয়েছে');
      Navigator.pop(context, saved);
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
      setState(() { selectedFrame = ''; pendingFrame = ''; saving = false; });
      Navigator.pop(context, '');
    } catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      _message('ফ্রেম সরানো যায়নি: $e');
    }
  }

  void _message(String value) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Widget _tabs() => SizedBox(
    height: 58,
    child: ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      scrollDirection: Axis.horizontal,
      itemCount: tabs.length,
      separatorBuilder: (_, __) => const SizedBox(width: 10),
      itemBuilder: (context, i) {
        final active = tab == i;
        return GestureDetector(
          onTap: () => setState(() => tab = i),
          child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 19, vertical: 12),
            decoration: BoxDecoration(gradient: active ? const LinearGradient(colors: [Color(0xFF22BCEB), Color(0xFF20E6C2)]) : null, color: active ? null : Colors.white.withOpacity(.3), borderRadius: BorderRadius.circular(9)),
            child: Text(tabs[i], style: TextStyle(color: active ? Colors.white : const Color(0xFF315B56), fontWeight: FontWeight.w800, fontSize: 14)),
          ),
        );
      },
    ),
  );

  Widget _frameCard(FrameInfo f) {
    final active = pendingFrame == f.id;
    final applied = selectedFrame == f.id;
    return GestureDetector(
      onTap: () => setState(() => pendingFrame = f.id),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: active ? const Color(0xFF21DCC4) : const Color(0xFF8BE5D9), width: active ? 2 : 1)),
        child: Column(children: [
          Expanded(child: Stack(children: [
            Center(child: Container(width: 112, height: 112, padding: const EdgeInsets.all(5), decoration: BoxDecoration(shape: BoxShape.circle, gradient: SweepGradient(colors: [f.colors[0], f.colors[1], f.colors[2], f.colors[0]]), boxShadow: [BoxShadow(color: f.colors[1].withOpacity(.25), blurRadius: 12)]), child: Container(padding: const EdgeInsets.all(5), decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white), child: Container(decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFFF7FFFC)), child: Icon(Icons.person, size: 58, color: f.colors[1]))))),
            Positioned(left: 0, top: 3, child: CircleAvatar(radius: 15, backgroundColor: f.colors[1], child: Icon(f.symbol, color: Colors.white, size: 17))),
            if (active) const Positioned(right: 1, top: 1, child: CircleAvatar(radius: 13, backgroundColor: Color(0xFF5865F2), child: Icon(Icons.check, color: Colors.white, size: 17))),
          ])),
          const SizedBox(height: 8),
          Text(f.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF414141), fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(applied ? 'Applied' : f.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF666666), fontSize: 11)),
        ]),
      ),
    );
  }

  Widget _emptyTab() {
    final labels = ['','আপনার ব্যাগে এখনো VIP আইটেম নেই','আপনার ব্যাগে এখনো কোনো Vehicle নেই','আপনার ব্যাগে এখনো কোনো Chat Bubble নেই','আপনার ব্যাগে এখনো কোনো Theme নেই'];
    final icons = [Icons.diamond, Icons.workspace_premium, Icons.directions_car, Icons.chat_bubble, Icons.palette];
    return Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisSize: MainAxisSize.min, children: [
      Icon(icons[tab], size: 58, color: const Color(0xFF25CDB5)),
      const SizedBox(height: 14),
      Text(labels[tab], textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF526A65), fontSize: 15, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      const Text('এই ক্যাটাগরির আইটেম যোগ করতে Inventory ও Supabase সংযোগ প্রয়োজন।', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF7A8B87), fontSize: 12)),
    ])));
  }

  @override
  Widget build(BuildContext context) {
    final isFrames = tab == 0;
    return Scaffold(
      backgroundColor: const Color(0xFFF5FFFC),
      appBar: AppBar(title: const Text('Decoration', style: TextStyle(color: Color(0xFF152B27), fontWeight: FontWeight.w700)), centerTitle: true, backgroundColor: const Color(0xFFB8F5E5), foregroundColor: const Color(0xFF152B27), elevation: 0, actions: [IconButton(onPressed: loading || saving ? null : _loadFrame, icon: const Icon(Icons.refresh))]),
      body: loading ? const Center(child: CircularProgressIndicator(color: Color(0xFF20CDB9))) : Stack(children: [
        const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFB5F4E2), Color(0xFFF7FFFC), Colors.white])))),
        Column(children: [
          _tabs(),
          Expanded(child: isFrames ? GridView.builder(padding: const EdgeInsets.fromLTRB(14, 10, 14, 105), itemCount: vipFrames.length, gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: .78), itemBuilder: (context, i) => _frameCard(vipFrames[i])) : _emptyTab()),
        ]),
        if (isFrames) Positioned(left: 24, right: 24, bottom: 18, child: SizedBox(height: 58, child: ElevatedButton(onPressed: saving || pendingFrame.isEmpty || pendingFrame == selectedFrame ? null : _applyFrame, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF20DCC4), disabledBackgroundColor: const Color(0xFF9ADFD4), foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))), child: saving ? const SizedBox(width: 23, height: 23, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text(pendingFrame == selectedFrame ? 'Used' : 'Use', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))))),
        if (isFrames && selectedFrame.isNotEmpty) Positioned(right: 18, bottom: 88, child: TextButton(onPressed: saving ? null : _removeFrame, child: const Text('Remove applied frame', style: TextStyle(color: Color(0xFF167C6D), fontWeight: FontWeight.w700)))),
      ]),
    );
  }
}
