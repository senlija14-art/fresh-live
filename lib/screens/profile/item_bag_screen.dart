
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const Color bagDarkGreen = Color(0xFF003D25);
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
  FrameInfo(
    id: 'royal_gold',
    name: 'Royal Gold',
    subtitle: 'Golden Royal Crown',
    colors: [Color(0xFFFFE58A), Color(0xFFB87500), Color(0xFFFFD700)],
    symbol: Icons.workspace_premium,
  ),
  FrameInfo(
    id: 'diamond_ice',
    name: 'Diamond Ice',
    subtitle: 'Crystal Diamond',
    colors: [Color(0xFFB9F6FF), Color(0xFF2196F3), Color(0xFFE1F5FE)],
    symbol: Icons.diamond,
  ),
  FrameInfo(
    id: 'purple_king',
    name: 'Purple King',
    subtitle: 'King of Purple',
    colors: [Color(0xFFE1B8FF), Color(0xFF7200C8), Color(0xFFB65CFF)],
    symbol: Icons.auto_awesome,
  ),
  FrameInfo(
    id: 'rose_queen',
    name: 'Rose Queen',
    subtitle: 'Royal Rose',
    colors: [Color(0xFFFFB6D5), Color(0xFFD81B60), Color(0xFFFF80AB)],
    symbol: Icons.favorite,
  ),
  FrameInfo(
    id: 'dragon_flame',
    name: 'Dragon Flame',
    subtitle: 'Legendary Dragon',
    colors: [Color(0xFFFFD180), Color(0xFFD84315), Color(0xFFFF5722)],
    symbol: Icons.local_fire_department,
  ),
  FrameInfo(
    id: 'neon_cyber',
    name: 'Neon Cyber',
    subtitle: 'Neon Light',
    colors: [Color(0xFF80FFFF), Color(0xFF0066FF), Color(0xFFE040FB)],
    symbol: Icons.bolt,
  ),
  FrameInfo(
    id: 'celestial',
    name: 'Celestial',
    subtitle: 'Heavenly Star',
    colors: [Color(0xFFFFF59D), Color(0xFF3949AB), Color(0xFF80DEEA)],
    symbol: Icons.stars,
  ),
  FrameInfo(
    id: 'emerald',
    name: 'Emerald Royal',
    subtitle: 'Green Royal',
    colors: [Color(0xFFB9F6CA), Color(0xFF008B45), Color(0xFF69F0AE)],
    symbol: Icons.eco,
  ),
  FrameInfo(
    id: 'galaxy',
    name: 'Galaxy VIP',
    subtitle: 'Galaxy Universe',
    colors: [Color(0xFFE1BEE7), Color(0xFF311B92), Color(0xFF7C4DFF)],
    symbol: Icons.nightlight_round,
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
      return Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(3),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: bagGold,
        ),
        child: ClipOval(child: child),
      );
    }

    return SizedBox(
      width: size + 15,
      height: size + 19,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size + 10,
            height: size + 10,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: frame.colors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: frame.colors[1].withOpacity(0.55),
                  blurRadius: 12,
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
          Positioned(
            top: 0,
            child: Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: frame.colors),
                border: Border.all(color: Colors.white, width: 1),
              ),
              child: Icon(
                frame.symbol,
                color: Colors.white,
                size: size * 0.20,
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            child: Icon(
              Icons.auto_awesome,
              color: frame.colors.first,
              size: size * 0.22,
            ),
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: Icon(
              Icons.auto_awesome,
              color: frame.colors.last,
              size: size * 0.22,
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
    if (saving) return;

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
        const SnackBar(
          content: Text('VIP Frame successfully applied!'),
          backgroundColor: bagDarkGreen,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3FAF5),
      appBar: AppBar(
        title: const Text(
          'My Item Bag',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: bagDarkGreen,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            margin: const EdgeInsets.all(14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF003D25), Color(0xFF087C49)],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: bagGold, width: 1.5),
            ),
            child: const Column(
              children: [
                Icon(Icons.workspace_premium, color: bagGold, size: 38),
                SizedBox(height: 8),
                Text(
                  'VIP FRAME COLLECTION',
                  style: TextStyle(
                    color: bagGold,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Choose a frame for your profile ID',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
              itemCount: vipFrames.length,
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.79,
              ),
              itemBuilder: (context, index) {
                final frame = vipFrames[index];
                final isSelected = selectedFrame == frame.id;

                return Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(
                      color: isSelected
                          ? frame.colors[1]
                          : const Color(0xFFDCEBE1),
                      width: isSelected ? 2 : 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: frame.colors[1].withOpacity(0.10),
                        blurRadius: 9,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      VipFrameAvatar(
                        frameId: frame.id,
                        size: 76,
                        child: Container(
                          color: const Color(0xFF174A35),
                          child: const Icon(
                            Icons.person,
                            color: Colors.white,
                            size: 48,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        frame.name,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: bagDarkGreen,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        frame.subtitle,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        height: 35,
                        child: ElevatedButton(
                          onPressed: saving || isSelected
                              ? null
                              : () => _useFrame(frame.id),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: frame.colors[1],
                            disabledBackgroundColor: isSelected
                                ? const Color(0xFF087C49)
                                : Colors.grey.shade300,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Text(
                            isSelected ? 'APPLIED ✓' : 'USE FRAME',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          if (saving)
            const LinearProgressIndicator(
              color: bagDarkGreen,
              backgroundColor: Color(0xFFDCEBE1),
            ),
        ],
      ),
    );
  }
}
