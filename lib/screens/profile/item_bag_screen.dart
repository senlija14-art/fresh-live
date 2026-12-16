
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
  final String asset;
  final List<Color> colors;
  final IconData symbol;

  const FrameInfo({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.asset,
    required this.colors,
    required this.symbol,
  });
}

const List<FrameInfo> vipFrames = [
  FrameInfo(
    id: 'royal_gold',
    name: 'Royal Gold',
    subtitle: 'Golden Royal Crown',
    asset: 'assets/frames/royal_gold.png',
    colors: [Color(0xFFFFF1A8), Color(0xFFFFB300), Color(0xFFFFE58A)],
    symbol: Icons.workspace_premium,
  ),
  FrameInfo(
    id: 'diamond_ice',
    name: 'Diamond Ice',
    subtitle: 'Crystal Diamond',
    asset: 'assets/frames/diamond_ice.png',
    colors: [Color(0xFFE0FFFF), Color(0xFF2196F3), Color(0xFF80DEEA)],
    symbol: Icons.diamond,
  ),
  FrameInfo(
    id: 'dragon_king',
    name: 'Dragon King',
    subtitle: 'Legendary Dragon',
    asset: 'assets/frames/dragon_king.png',
    colors: [Color(0xFFFFE082), Color(0xFFB71C1C), Color(0xFFFF9800)],
    symbol: Icons.local_fire_department,
  ),
  FrameInfo(
    id: 'black_vip',
    name: 'Black VIP',
    subtitle: 'Elite Royal Style',
    asset: 'assets/frames/black_vip.png',
    colors: [Color(0xFFEEEEEE), Color(0xFF424242), Color(0xFFFFD45C)],
    symbol: Icons.stars,
  ),
  FrameInfo(
    id: 'royal_wings',
    name: 'Royal Wings',
    subtitle: 'Heavenly Wings',
    asset: 'assets/frames/royal_wings.png',
    colors: [Color(0xFFFFFFFF), Color(0xFF80CBC4), Color(0xFFFFE0B2)],
    symbol: Icons.auto_awesome,
  ),
  FrameInfo(
    id: 'golden_lion',
    name: 'Golden Lion',
    subtitle: 'King Of Power',
    asset: 'assets/frames/golden_lion.png',
    colors: [Color(0xFFFFD180), Color(0xFFB77900), Color(0xFFFFE082)],
    symbol: Icons.military_tech,
  ),
  FrameInfo(
    id: 'crystal_heart',
    name: 'Crystal Heart',
    subtitle: 'Royal Love',
    asset: 'assets/frames/crystal_heart.png',
    colors: [Color(0xFFFF80AB), Color(0xFFC2185B), Color(0xFFFFD1DC)],
    symbol: Icons.favorite,
  ),
  FrameInfo(
    id: 'fire_phoenix',
    name: 'Fire Phoenix',
    subtitle: 'Fire Wings',
    asset: 'assets/frames/fire_phoenix.png',
    colors: [Color(0xFFFFD180), Color(0xFFE65100), Color(0xFFFF5252)],
    symbol: Icons.local_fire_department,
  ),
  FrameInfo(
    id: 'blue_sapphire',
    name: 'Blue Sapphire',
    subtitle: 'Royal Blue Crystal',
    asset: 'assets/frames/blue_sapphire.png',
    colors: [Color(0xFFB3E5FC), Color(0xFF1565C0), Color(0xFF80DEEA)],
    symbol: Icons.diamond,
  ),
  FrameInfo(
    id: 'pink_royal',
    name: 'Pink Royal',
    subtitle: 'Princess Edition',
    asset: 'assets/frames/pink_royal.png',
    colors: [Color(0xFFF8BBD0), Color(0xFFC2185B), Color(0xFFFF80AB)],
    symbol: Icons.favorite,
  ),
  FrameInfo(
    id: 'emerald_king',
    name: 'Emerald King',
    subtitle: 'Green Royal Power',
    asset: 'assets/frames/emerald_king.png',
    colors: [Color(0xFFA5D6A7), Color(0xFF087C49), Color(0xFF20D99A)],
    symbol: Icons.workspace_premium,
  ),
  FrameInfo(
    id: 'music_star',
    name: 'Music Star',
    subtitle: 'Music Legend',
    asset: 'assets/frames/music_star.png',
    colors: [Color(0xFFE1BEE7), Color(0xFF651FFF), Color(0xFFE040FB)],
    symbol: Icons.music_note,
  ),
  FrameInfo(
    id: 'silver_crown',
    name: 'Silver Crown',
    subtitle: 'Royal Silver',
    asset: 'assets/frames/silver_crown.png',
    colors: [Color(0xFFFFFFFF), Color(0xFF78909C), Color(0xFFCFD8DC)],
    symbol: Icons.workspace_premium,
  ),
  FrameInfo(
    id: 'galaxy_vip',
    name: 'Galaxy VIP',
    subtitle: 'Universe Royal',
    asset: 'assets/frames/galaxy_vip.png',
    colors: [Color(0xFFE1BEE7), Color(0xFF311B92), Color(0xFF7C4DFF)],
    symbol: Icons.nightlight_round,
  ),
  FrameInfo(
    id: 'ice_queen',
    name: 'Ice Queen',
    subtitle: 'Frozen Crystal',
    asset: 'assets/frames/ice_queen.png',
    colors: [Color(0xFFE1F5FE), Color(0xFF0288D1), Color(0xFFB3E5FC)],
    symbol: Icons.ac_unit,
  ),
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
          padding: const EdgeInsets.all(4),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: bagGold,
          ),
          child: ClipOval(child: child),
        ),
      );
    }

    return SizedBox(
      width: size + 34,
      height: size + 38,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size,
            height: size,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: frame.colors),
              boxShadow: [
                BoxShadow(
                  color: frame.colors[1].withOpacity(0.7),
                  blurRadius: 15,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
              ),
              child: ClipOval(child: child),
            ),
          ),

          Positioned.fill(
            child: Image.asset(
              frame.asset,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return const SizedBox.shrink();
              },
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
  bool saving = false;

  @override
  void initState() {
    super.initState();
    selectedFrame = widget.currentFrame;
  }

  Future<void> _useFrame(String frameId) async {
    if (saving || selectedFrame == frameId) return;

    final user = Supabase.instance.client.auth.currentUser;

    if (user == null) {
      _message('Please login first');
      return;
    }

    setState(() => saving = true);

    try {
      await Supabase.instance.client
          .from('profiles')
          .update({'selected_frame': frameId})
          .eq('user_id', user.id);

      if (!mounted) return;

      setState(() {
        selectedFrame = frameId;
        saving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${frameInfo(frameId)!.name} applied successfully!'),
          backgroundColor: bagGreen,
        ),
      );

      Navigator.pop(context, frameId);
    } catch (e) {
      if (!mounted) return;
      setState(() => saving = false);
      _message('Frame save failed: $e');
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Widget _buildPreview(FrameInfo frame) {
    return VipFrameAvatar(
      frameId: frame.id,
      size: 82,
      child: Container(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [Color(0xFF315C47), Color(0xFF10291D)],
          ),
        ),
        child: const Icon(
          Icons.person,
          color: Colors.white,
          size: 49,
        ),
      ),
    );
  }

  Widget _buildFrameCard(FrameInfo frame) {
    final isSelected = selectedFrame == frame.id;

    return Container(
      padding: const EdgeInsets.fromLTRB(5, 9, 5, 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isSelected
              ? [
                  const Color(0xFF155C3D),
                  const Color(0xFF082C1D),
                ]
              : [
                  const Color(0xFF153C2C),
                  const Color(0xFF092319),
                ],
        ),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: isSelected ? bagGold : frame.colors[1].withOpacity(0.7),
          width: isSelected ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: frame.colors[1].withOpacity(0.17),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildPreview(frame),
          const SizedBox(height: 7),
          Text(
            frame.name,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            frame.subtitle,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white60,
              fontSize: 9,
            ),
          ),
          const SizedBox(height: 7),
          SizedBox(
            width: double.infinity,
            height: 31,
            child: ElevatedButton(
              onPressed: saving || isSelected
                  ? null
                  : () => _useFrame(frame.id),
              style: ElevatedButton.styleFrom(
                backgroundColor: isSelected
                    ? const Color(0xFF087C49)
                    : frame.colors[1],
                disabledBackgroundColor: isSelected
                    ? const Color(0xFF087C49)
                    : Colors.grey.shade700,
                foregroundColor: Colors.white,
                padding: EdgeInsets.zero,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              child: Text(
                isSelected ? 'APPLIED ✓' : 'USE FRAME',
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                ),
              ),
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
        title: const Text(
          'Item Bag',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
          ),
        ),
        backgroundColor: bagDarkGreen,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(12, 12, 12, 10),
            padding: const EdgeInsets.symmetric(
              vertical: 17,
              horizontal: 12,
            ),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF075C3A),
                  Color(0xFF00301E),
                  Color(0xFF087C49),
                ],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: bagGold, width: 1.3),
              boxShadow: [
                BoxShadow(
                  color: bagGold.withOpacity(0.12),
                  blurRadius: 15,
                ),
              ],
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.workspace_premium,
                  color: bagGold,
                  size: 38,
                ),
                SizedBox(height: 7),
                Text(
                  'VIP FRAME COLLECTION',
                  style: TextStyle(
                    color: bagGold,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Choose your royal identity frame',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 2, 14, 10),
            child: Row(
              children: [
                const Icon(
                  Icons.diamond,
                  color: bagGold,
                  size: 19,
                ),
                const SizedBox(width: 7),
                const Text(
                  'Premium Frames',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Text(
                  '${vipFrames.length} Frames',
                  style: const TextStyle(
                    color: bagBrightGreen,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(11, 3, 11, 20),
              itemCount: vipFrames.length,
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 11,
                crossAxisSpacing: 9,
                childAspectRatio: 0.65,
              ),
              itemBuilder: (context, index) {
                return _buildFrameCard(vipFrames[index]);
              },
            ),
          ),
          if (saving)
            const LinearProgressIndicator(
              color: bagBrightGreen,
              backgroundColor: bagGreen,
            ),
        ],
      ),
    );
  }
}
