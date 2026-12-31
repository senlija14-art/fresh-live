import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/app_theme.dart';
import '../bag/item_bag_screen.dart';
import '../profile/edit_profile_screen.dart';
import '../store/store_screen.dart';
import '../wallet/wallet_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const Color _bgTop = Color(0xFF3B075F);
  static const Color _bgMid = Color(0xFF68149A);
  static const Color _bgBottom = Color(0xFF210333);
  static const Color _purple = Color(0xFF8B2CC0);
  static const Color _purpleLight = Color(0xFFD77BFF);
  static const Color _gold = Color(0xFFFFD978);
  static const Color _cream = Color(0xFFFFF4D8);
  static const Color _green = Color(0xFF07563D);
  static const Color _red = Color(0xFFB52B42);

  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _profile;

  SupabaseClient get _client => Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final user = _client.auth.currentUser;
      if (user == null) {
        throw Exception('ব্যবহারকারী লগইন করা নেই।');
      }

      final result = await _client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (!mounted) return;
      setState(() {
        _profile = result;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  int _number(String key) {
    final value = _profile?[key];
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  Future<void> _openEditProfile(String name) async {
    final updatedName = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(currentName: name),
      ),
    );
    if (updatedName != null && mounted) {
      await _loadProfile();
    }
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _cream,
        title: const Text('লগআউট'),
        content: const Text('আপনি কি অ্যাকাউন্ট থেকে লগআউট করতে চান?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('না'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('হ্যাঁ, লগআউট'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    await _client.auth.signOut();
  }

  void _openStore() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const StoreScreen()),
    );
  }

  void _openWallet() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const WalletScreen()),
    );
  }

  void _openBag() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ItemBagScreen()),
    );
  }

  void _showNotConnected(String title, String detail) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _cream,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(17),
          side: const BorderSide(color: _gold, width: 1.5),
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: _bgBottom,
            fontWeight: FontWeight.w900,
          ),
        ),
        content: Text(detail),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('ঠিক আছে'),
          ),
        ],
      ),
    );
  }

  Widget _goldPanel({
    required Widget child,
    EdgeInsets padding = const EdgeInsets.all(10),
    double radius = 17,
    Color? color,
  }) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? _cream,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: _gold, width: 1.7),
        boxShadow: const [
          BoxShadow(
            color: Color(0x660D001B),
            blurRadius: 9,
            offset: Offset(0, 3),
          ),
          BoxShadow(
            color: Color(0x66FFE6A0),
            blurRadius: 4,
            spreadRadius: 0.5,
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _membershipCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Color> colors,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          height: 78,
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: _gold, width: 1.5),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x55000000),
                blurRadius: 5,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      style: const TextStyle(
                        color: _cream,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(icon, color: _gold, size: 34),
            ],
          ),
        ),
      ),
    );
  }

  Widget _svipBanner() {
    return InkWell(
      onTap: _openStore,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        height: 70,
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _gold, width: 1.8),
          gradient: const LinearGradient(
            colors: [Color(0xFF8D183E), Color(0xFFD34A37), Color(0xFF6B123A)],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x66000000),
              blurRadius: 7,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'SVIP',
                    style: TextStyle(
                      color: _cream,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    'Super Many SVIP Privileges',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.workspace_premium_rounded,
              color: _gold,
              size: 48,
            ),
          ],
        ),
      ),
    );
  }

  Widget _shortcut({
    required String title,
    required IconData icon,
    required VoidCallback onTap,
    Color iconColor = _green,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 43,
              height: 43,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                gradient: const LinearGradient(
                  colors: [Color(0xFFFFF4D1), Color(0xFFE9D49B)],
                ),
                border: Border.all(color: _gold, width: 1.2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x332D1700),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(icon, color: iconColor, size: 28),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _cream,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuRow({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: Container(
        height: 43,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          color: const Color(0x22FFFFFF),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: const Color(0x55FFE0A0)),
        ),
        child: Row(
          children: [
            Icon(icon, color: _gold, size: 21),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: _cream,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: _gold,
              size: 21,
            ),
          ],
        ),
      ),
    );
  }

  Widget _profileBody() {
    final profile = _profile;
    final name = (profile?['display_name'] ?? 'Fresh Live User').toString();
    final publicId = (profile?['public_id'] ?? '—').toString();
    final level = (profile?['level'] ?? 0).toString();
    final photoUrl = profile?['photo_url']?.toString();
    final email = _client.auth.currentUser?.email ??
        _client.auth.currentUser?.phone ??
        '—';

    final follow = _number('following_count');
    final fans = _number('followers_count');
    final visitors = _number('visitor_count');

    return RefreshIndicator(
      color: _purpleLight,
      onRefresh: _loadProfile,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF4B0A72), Color(0xFF8C2BC1), Color(0xFF33054F)],
              ),
              border: Border.all(color: _gold, width: 1.5),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x77000000),
                  blurRadius: 9,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: _gold, width: 2),
                    boxShadow: const [
                      BoxShadow(color: Color(0x99FFD978), blurRadius: 7),
                    ],
                  ),
                  child: CircleAvatar(
                    radius: 31,
                    backgroundColor: _cream,
                    backgroundImage: photoUrl != null && photoUrl.isNotEmpty
                        ? NetworkImage(photoUrl)
                        : null,
                    child: photoUrl == null || photoUrl.isEmpty
                        ? const Icon(Icons.person, color: _purple, size: 34)
                        : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    onTap: () => _openEditProfile(name),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _cream,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: _green,
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(color: _gold),
                              ),
                              child: const Text(
                                'ID',
                                style: TextStyle(
                                  color: _cream,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: Text(
                                publicId,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            InkWell(
                              onTap: () async {
                                await Clipboard.setData(
                                  ClipboardData(text: publicId),
                                );
                                if (!mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('ID কপি হয়েছে'),
                                    duration: Duration(seconds: 1),
                                  ),
                                );
                              },
                              child: const Icon(
                                Icons.copy_rounded,
                                color: _gold,
                                size: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Edit profile',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _openEditProfile(name),
                  icon: const Icon(
                    Icons.chevron_right_rounded,
                    color: _cream,
                    size: 25,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 9),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0x22FFFFFF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0x66FFE0A0)),
            ),
            child: Row(
              children: [
                _stat('♟', follow, 'Follow'),
                _stat('♟', fans, 'Fans'),
                _stat('◉', visitors, 'Visitors'),
              ],
            ),
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              _membershipCard(
                title: 'VIP',
                subtitle: 'More Privileges',
                icon: Icons.workspace_premium_rounded,
                colors: const [Color(0xFF08734D), Color(0xFF013522)],
                onTap: _openStore,
              ),
              const SizedBox(width: 8),
              _membershipCard(
                title: 'Family',
                subtitle: 'A glorious group',
                icon: Icons.shield_rounded,
                colors: const [Color(0xFF7020A1), Color(0xFF2A0649)],
                onTap: () => _showNotConnected(
                  'Family',
                  'Family group management screen is not currently available in this project.',
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          _svipBanner(),
          const SizedBox(height: 10),
          _goldPanel(
            padding: const EdgeInsets.fromLTRB(7, 9, 7, 7),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _shortcut(
                        title: 'Wallet',
                        icon: Icons.account_balance_wallet_rounded,
                        onTap: _openWallet,
                      ),
                    ),
                    Expanded(
                      child: _shortcut(
                        title: 'Store',
                        icon: Icons.storefront_rounded,
                        onTap: _openStore,
                      ),
                    ),
                    Expanded(
                      child: _shortcut(
                        title: 'Backpack',
                        icon: Icons.backpack_rounded,
                        onTap: _openBag,
                      ),
                    ),
                    Expanded(
                      child: _shortcut(
                        title: 'Level',
                        icon: Icons.military_tech_rounded,
                        onTap: () => _showNotConnected(
                          'Level',
                          'Level details are not available as a separate screen yet. Your current level is LV $level.',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Expanded(
                      child: _shortcut(
                        title: 'Honor',
                        icon: Icons.workspace_premium_rounded,
                        onTap: () => _showNotConnected(
                          'Honor',
                          'Honor details are not connected to a screen yet.',
                        ),
                      ),
                    ),
                    Expanded(
                      child: _shortcut(
                        title: 'CP',
                        icon: Icons.favorite_rounded,
                        onTap: () => _showNotConnected(
                          'CP',
                          'CP details are not connected to a screen yet.',
                        ),
                      ),
                    ),
                    Expanded(
                      child: _shortcut(
                        title: 'Task Center',
                        icon: Icons.assignment_turned_in_rounded,
                        onTap: () => _showNotConnected(
                          'Task Center',
                          'Task Center is not currently available as a separate screen.',
                        ),
                      ),
                    ),
                    const Expanded(child: SizedBox()),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _menuRow(
            icon: Icons.work_outline_rounded,
            title: 'Work Center',
            onTap: () => _showNotConnected(
              'Work Center',
              'Work Center is not currently available as a separate screen.',
            ),
          ),
          const SizedBox(height: 7),
          _menuRow(
            icon: Icons.settings_rounded,
            title: 'Settings',
            onTap: () => _showNotConnected(
              'Settings',
              'Settings screen is not currently available in the current repository path.',
            ),
          ),
          const SizedBox(height: 7),
          _menuRow(
            icon: Icons.logout_rounded,
            title: 'Log out',
            onTap: _signOut,
          ),
          const SizedBox(height: 8),
          Text(
            email,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xCCFFFFFF),
              fontSize: 9,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String icon, int value, String label) {
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                icon,
                style: const TextStyle(
                  color: _gold,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                '$value',
                style: const TextStyle(
                  color: _cream,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFE8D8F1),
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgBottom,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_bgTop, _bgMid, _bgBottom],
          ),
        ),
        child: SafeArea(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: _gold),
                )
              : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              color: _gold,
                              size: 38,
                            ),
                            const SizedBox(height: 9),
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: _cream),
                            ),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: _loadProfile,
                              child: const Text('আবার চেষ্টা করো'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : _profileBody(),
        ),
      ),
    );
  }
}
