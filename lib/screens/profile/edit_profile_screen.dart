import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../bag/item_bag_screen.dart';
import 'edit_profile_screen.dart';
import '../store/store_screen.dart';
import '../wallet/wallet_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const Color _top = Color(0xFF3B075F);
  static const Color _mid = Color(0xFF7415A4);
  static const Color _bottom = Color(0xFF210333);
  static const Color _gold = Color(0xFFFFD978);
  static const Color _cream = Color(0xFFFFF4D8);
  static const Color _red = Color(0xFFB52B42);

  final SupabaseClient _client = Supabase.instance.client;
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _profile;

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
      if (user == null) throw Exception('ব্যবহারকারী লগইন করা নেই।');

      // Fresh Live profiles table uses user_id, not id.
      final data = await _client
          .from('profiles')
          .select()
          .eq('user_id', user.id)
          .maybeSingle();

      if (!mounted) return;
      setState(() {
        _profile = data;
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

  int _number(String key) {
    final value = _profile?[key];
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  Future<void> _editProfile() async {
    final name = (_profile?['display_name'] ?? 'Fresh Live User').toString();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(currentName: name),
      ),
    );
    if (mounted) _loadProfile();
  }

  Future<void> _copyId() async {
    final id = (_profile?['public_id'] ?? '').toString();
    if (id.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: id));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('ID কপি হয়েছে')),
    );
  }

  Future<void> _logout() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('লগআউট'),
        content: const Text('আপনি কি লগআউট করতে চান?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('না')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _red),
            onPressed: () => Navigator.pop(c, true),
            child: const Text('লগআউট'),
          ),
        ],
      ),
    );
    if (yes == true) await _client.auth.signOut();
  }

  void _message(String title, String detail) {
    showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(detail),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('ঠিক আছে')),
        ],
      ),
    );
  }

  Widget _card({required Widget child, Color color = const Color(0xFFFFF4D8), EdgeInsets padding = const EdgeInsets.all(9)}) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _gold, width: 1.6),
        boxShadow: const [
          BoxShadow(color: Color(0x55000000), blurRadius: 7, offset: Offset(0, 3)),
        ],
      ),
      child: child,
    );
  }

  Widget _membership(String title, String subtitle, IconData icon, List<Color> colors, VoidCallback tap) {
    return Expanded(
      child: InkWell(
        onTap: tap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 70,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _gold, width: 1.5),
            gradient: LinearGradient(colors: colors),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(color: _cream, fontSize: 16, fontWeight: FontWeight.w900)),
                    Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 9)),
                  ],
                ),
              ),
              Icon(icon, color: _gold, size: 31),
            ],
          ),
        ),
      ),
    );
  }

  Widget _shortcut(String title, IconData icon, VoidCallback tap) {
    return Expanded(
      child: InkWell(
        onTap: tap,
        borderRadius: BorderRadius.circular(9),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 1),
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  gradient: const LinearGradient(colors: [Color(0xFFFFF4D1), Color(0xFFE9D49B)]),
                  border: Border.all(color: _gold),
                ),
                child: Icon(icon, color: const Color(0xFF07563D), size: 26),
              ),
              const SizedBox(height: 3),
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _cream, fontSize: 9, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menu(String title, IconData icon, VoidCallback tap) {
    return InkWell(
      onTap: tap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          color: const Color(0x22FFFFFF),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0x66FFE0A0)),
        ),
        child: Row(
          children: [
            Icon(icon, color: _gold, size: 20),
            const SizedBox(width: 9),
            Expanded(child: Text(title, style: const TextStyle(color: _cream, fontSize: 12, fontWeight: FontWeight.w700))),
            const Icon(Icons.chevron_right, color: _gold, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _stat(String value, String label, IconData icon) {
    return Expanded(
      child: Column(
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, color: _gold, size: 15),
            const SizedBox(width: 4),
            Text(value, style: const TextStyle(color: _cream, fontWeight: FontWeight.w900, fontSize: 16)),
          ]),
          Text(label, style: const TextStyle(color: Color(0xFFE8D8F1), fontSize: 10)),
        ],
      ),
    );
  }

  Widget _body() {
    final p = _profile ?? {};
    final name = (p['display_name'] ?? 'Fresh Live User').toString();
    final publicId = (p['public_id'] ?? '—').toString();
    final photo = p['photo_url']?.toString() ?? '';
    final level = (p['level'] ?? 1).toString();

    return RefreshIndicator(
      color: _gold,
      onRefresh: _loadProfile,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(11, 8, 11, 12),
        children: [
          _card(
            color: const Color(0xFF5A117E),
            child: Row(children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: _cream,
                backgroundImage: photo.isNotEmpty ? NetworkImage(photo) : null,
                child: photo.isEmpty ? const Icon(Icons.person, color: _top, size: 32) : null,
              ),
              const SizedBox(width: 9),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: _cream, fontSize: 17, fontWeight: FontWeight.w900)),
                const SizedBox(height: 4),
                Row(children: [
                  const Text('ID ', style: TextStyle(color: _gold, fontWeight: FontWeight.bold, fontSize: 10)),
                  Flexible(child: Text(publicId, style: const TextStyle(color: Colors.white, fontSize: 11))),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints.tightFor(width: 26, height: 26),
                    padding: EdgeInsets.zero,
                    onPressed: _copyId,
                    icon: const Icon(Icons.copy, color: _gold, size: 13),
                  ),
                ]),
              ])),
              IconButton(onPressed: _editProfile, icon: const Icon(Icons.chevron_right, color: _cream)),
            ]),
          ),
          const SizedBox(height: 8),
          _card(
            color: const Color(0x225FFFFFFF),
            child: Row(children: [
              _stat('${_number('following_count')}', 'Follow', Icons.people),
              _stat('${_number('followers_count')}', 'Fans', Icons.groups),
              _stat('${_number('visitor_count')}', 'Visitors', Icons.visibility),
            ]),
          ),
          const SizedBox(height: 9),
          Row(children: [
            _membership('VIP', 'More Privileges', Icons.workspace_premium, const [Color(0xFF08734D), Color(0xFF013522)], () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StoreScreen()))),
            const SizedBox(width: 7),
            _membership('Family', 'A glorious group', Icons.shield, const [Color(0xFF7020A1), Color(0xFF2A0649)], () => _message('Family', 'Family screen is not connected yet.')),
          ]),
          const SizedBox(height: 8),
          InkWell(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StoreScreen())),
            child: Container(
              height: 64,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: _gold, width: 1.6),
                gradient: const LinearGradient(colors: [Color(0xFF8D183E), Color(0xFFD34A37), Color(0xFF6B123A)]),
              ),
              child: const Row(children: [
                Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('SVIP', style: TextStyle(color: _cream, fontSize: 21, fontWeight: FontWeight.w900)),
                  Text('Super Many SVIP Privileges', style: TextStyle(color: Colors.white, fontSize: 9)),
                ])),
                Icon(Icons.workspace_premium, color: _gold, size: 43),
              ]),
            ),
          ),
          const SizedBox(height: 9),
          _card(
            child: Column(children: [
              Row(children: [
                _shortcut('Wallet', Icons.account_balance_wallet, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WalletScreen()))),
                _shortcut('Store', Icons.storefront, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const StoreScreen()))),
                _shortcut('Backpack', Icons.backpack, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ItemBagScreen()))),
                _shortcut('Level', Icons.military_tech, () => _message('Level', 'আপনার বর্তমান Level: $level')),
              ]),
              Row(children: [
                _shortcut('Honor', Icons.workspace_premium, () => _message('Honor', 'Honor details are not connected yet.')),
                _shortcut('CP', Icons.favorite, () => _message('CP', 'CP details are not connected yet.')),
                _shortcut('Task Center', Icons.assignment_turned_in, () => _message('Task Center', 'Task Center is not connected yet.')),
                const Expanded(child: SizedBox()),
              ]),
            ]),
          ),
          const SizedBox(height: 9),
          _menu('Work Center', Icons.work_outline, () => _message('Work Center', 'Work Center is not connected yet.')),
          const SizedBox(height: 6),
          _menu('Settings', Icons.settings, () => _message('Settings', 'Settings screen is not connected yet.')),
          const SizedBox(height: 6),
          _menu('Log out', Icons.logout, _logout),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bottom,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_top, _mid, _bottom],
          ),
        ),
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: _gold))
              : _error != null
                  ? Center(child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.error_outline, color: _gold, size: 38),
                        const SizedBox(height: 8),
                        Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: _cream)),
                        const SizedBox(height: 12),
                        FilledButton(onPressed: _loadProfile, child: const Text('আবার চেষ্টা করো')),
                      ]),
                    ))
                  : _body(),
        ),
      ),
    );
  }
}
