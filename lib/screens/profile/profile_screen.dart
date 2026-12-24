import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'edit_profile_screen.dart';
import 'item_bag_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final SupabaseClient _db = Supabase.instance.client;
  Map<String, dynamic> _profile = {};
  bool _loading = true;
  bool _busy = false;
  int _following = 0;
  int _followers = 0;
  int _visitors = 0;
  bool _isFollowing = false;

  User? get _user => _db.auth.currentUser;
  bool get _isOwner => (_user?.email ?? '').toLowerCase() == 'taigarbd1990@gmail.com';
  String get _name => (_profile['display_name'] ?? _user?.userMetadata?['name'] ?? 'Fresh Live User').toString();
  String get _photo => (_profile['photo_url'] ?? '').toString();
  String get _frame => (_profile['selected_frame'] ?? '').toString();
  int get _coins => (_profile['coin_balance'] as num?)?.toInt() ?? 0;
  int get _sending => _isOwner ? 100 : ((_profile['sending_level'] as num?)?.toInt() ?? 0);
  int get _receiving => _isOwner ? 100 : ((_profile['receiving_level'] as num?)?.toInt() ?? 0);

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = _user;
    if (user == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      var row = await _db.from('profiles').select('user_id,display_name,photo_url,coin_balance,sending_level,receiving_level,selected_frame,level').eq('user_id', user.id).maybeSingle();
      row ??= await _db.from('profiles').upsert({
        'user_id': user.id,
        'display_name': user.userMetadata?['name'] ?? 'Fresh Live User',
        'photo_url': user.userMetadata?['avatar_url'] ?? '',
        'coin_balance': 100000,
        'sending_level': _isOwner ? 100 : 0,
        'receiving_level': _isOwner ? 100 : 0,
        'level': _isOwner ? 100 : 0,
        'selected_frame': '',
      }, onConflict: 'user_id').select('user_id,display_name,photo_url,coin_balance,sending_level,receiving_level,selected_frame,level').single();
      final stats = await Future.wait([
        _db.from('fresh_live_follows').select('follower_id').eq('following_id', user.id),
        _db.from('fresh_live_follows').select('following_id').eq('follower_id', user.id),
        _db.from('fresh_live_profile_visits').select('id').eq('profile_id', user.id),
      ]);
      if (!mounted) return;
      setState(() {
        _profile = Map<String, dynamic>.from(row!);
        _followers = (stats[0] as List).length;
        _following = (stats[1] as List).length;
        _visitors = (stats[2] as List).length;
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
      _message('Profile load failed: $e');
    }
  }

  void _message(String value) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }

  Future<void> _editProfile() async {
    final result = await Navigator.push<Map<String, dynamic>>(context, MaterialPageRoute(builder: (_) => EditProfileScreen(
      name: _name,
      bio: 'Welcome to Fresh Live',
      country: 'Bangladesh',
      gender: 'Male',
      birthDate: 'Not selected',
      photoUrl: _photo,
    )));
    if (result == null || _user == null) return;
    try {
      await _db.from('profiles').update({
        'display_name': result['name'] ?? _name,
        'photo_url': result['photoUrl'] ?? _photo,
      }).eq('user_id', _user!.id);
      await _loadProfile();
    } catch (e) {
      _message('Could not save profile: $e');
    }
  }

  Future<void> _openItemBag() async {
    final selected = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => ItemBagScreen(currentFrame: _frame)));
    if (selected != null) {
      if (mounted) setState(() => _profile['selected_frame'] = selected);
      await _loadProfile();
    }
  }

  Future<void> _claimReward() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final result = await _db.rpc('fresh_live_claim_daily_reward');
      final data = result is List && result.isNotEmpty ? result.first : result;
      final amount = data is Map ? data['amount'] : null;
      _message(amount == null ? 'Daily reward claimed.' : 'You received $amount coins!');
      await _loadProfile();
    } catch (e) {
      _message('Reward could not be claimed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openFamily() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => _SimpleDataPage(title: 'My Family', table: 'fresh_live_family_members', userColumn: 'user_id', emptyText: 'You have not joined a family yet.', actionLabel: 'Create Family', onAction: _createFamily)));
  }

  Future<void> _createFamily() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(context: context, builder: (context) => AlertDialog(
      title: const Text('Create Family'),
      content: TextField(controller: controller, maxLength: 40, decoration: const InputDecoration(hintText: 'Family name')),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Create'))],
    ));
    if (name == null || name.isEmpty) return;
    try {
      await _db.rpc('fresh_live_create_family', params: {'p_name': name});
      _message('Family created successfully.');
    } catch (e) {
      _message('Could not create family: $e');
    }
  }

  Future<void> _sendCpRequest() async {
    final controller = TextEditingController();
    final target = await showDialog<String>(context: context, builder: (context) => AlertDialog(
      title: const Text('CP Center'),
      content: TextField(controller: controller, decoration: const InputDecoration(labelText: 'Partner user UUID')),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Send request'))],
    ));
    if (target == null || target.isEmpty || _user == null) return;
    try {
      await _db.from('fresh_live_cp_requests').insert({'sender_id': _user!.id, 'receiver_id': target, 'status': 'pending'});
      _message('CP request sent.');
    } catch (e) {
      _message('Request failed. Check the user UUID: $e');
    }
  }

  Future<void> _vipRequest() async {
    if (_user == null) return;
    try {
      await _db.from('fresh_live_vip_requests').insert({'user_id': _user!.id, 'status': 'pending'});
      _message('VIP request sent to the app team.');
    } catch (e) {
      _message('VIP request failed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF172B4D);
    const blue = Color(0xFF2878E5);
    return Scaffold(
      backgroundColor: const Color(0xFFF2F7FD),
      body: SafeArea(child: _loading
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(onRefresh: _loadProfile, child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Row(children: [const Expanded(child: Text('My Profile', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: ink))), IconButton(onPressed: _loadProfile, icon: const Icon(Icons.refresh, color: blue))]),
            _profileCard(ink, blue),
            const SizedBox(height: 14),
            _statsCard(),
            const SizedBox(height: 14),
            _walletCard(),
            const SizedBox(height: 14),
            _sectionTitle('My Services'),
            _actionGrid([
              _ActionData('Daily Rewards', Icons.card_giftcard, const Color(0xFFFFA726), _claimReward),
              _ActionData('My Family', Icons.groups_rounded, const Color(0xFF7C4DFF), _openFamily),
              _ActionData('Item Bag', Icons.inventory_2_rounded, const Color(0xFF00A896), _openItemBag),
              _ActionData('CP Center', Icons.favorite_rounded, const Color(0xFFE84A75), _sendCpRequest),
              _ActionData('VIP Center', Icons.workspace_premium, const Color(0xFFFFB300), _vipRequest),
              _ActionData('Visitors', Icons.visibility_rounded, const Color(0xFF3996C8), () => _openList('Visitors', 'fresh_live_profile_visits', 'profile_id')),
            ]),
            const SizedBox(height: 14),
            _sectionTitle('Account'),
            _menuTile(Icons.edit_outlined, 'Edit Profile', _editProfile),
            _menuTile(Icons.copy_rounded, 'Copy User ID', () async { await Clipboard.setData(ClipboardData(text: _user?.id ?? '')); _message('User ID copied.'); }),
            _menuTile(Icons.logout_rounded, 'Sign Out', () async { await _db.auth.signOut(); }),
          ],
        )),
      ),
    );
  }

  Widget _profileCard(Color ink, Color blue) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFFFFFFF), Color(0xFFE3F0FF)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(22), boxShadow: [BoxShadow(color: Colors.blue.withOpacity(.08), blurRadius: 18, offset: const Offset(0, 7))]),
    child: Column(children: [
      Row(children: [
        Stack(alignment: Alignment.center, children: [
          Container(width: 86, height: 86, padding: const EdgeInsets.all(3), decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _frame.isNotEmpty ? const Color(0xFFFFC247) : blue, width: 3)), child: CircleAvatar(backgroundColor: const Color(0xFFDCEBFA), backgroundImage: _photo.isNotEmpty ? NetworkImage(_photo) : null, child: _photo.isEmpty ? const Icon(Icons.person, size: 42, color: blue) : null)),
          if (_frame.isNotEmpty) const Positioned(bottom: -2, child: Icon(Icons.auto_awesome, color: Color(0xFFFFB300), size: 20)),
        ]),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_name, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: ink)),
          const SizedBox(height: 5),
          if (_isOwner) Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: const Color(0xFFFFE7E5), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFFE64B42))), child: const Text('Apps Owner', style: TextStyle(color: Color(0xFFC62828), fontWeight: FontWeight.w900, fontSize: 11))),
          const SizedBox(height: 6),
          Text('ID: ${_user?.id.substring(0, 8) ?? '--------'}', style: TextStyle(color: ink.withOpacity(.62), fontSize: 12)),
        ])),
        IconButton(onPressed: _editProfile, icon: const Icon(Icons.edit, color: blue)),
      ]),
      const SizedBox(height: 18),
      Row(children: [Expanded(child: _levelBox('SENDING LEVEL', _sending)), const SizedBox(width: 10), Expanded(child: _levelBox('RECEIVING LEVEL', _receiving))]),
    ]),
  );

  Widget _levelBox(String label, int level) => Container(padding: const EdgeInsets.symmetric(vertical: 10), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(13)), child: Column(children: [Text(label, style: const TextStyle(fontSize: 9, color: Color(0xFF71839B), fontWeight: FontWeight.w700)), const SizedBox(height: 4), Text('LV $level', style: const TextStyle(fontSize: 17, color: Color(0xFF2878E5), fontWeight: FontWeight.w900))]));

  Widget _statsCard() => Container(padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8), decoration: _cardDecoration(), child: Row(children: [
    _stat('Following', _following, () => _openList('Following', 'fresh_live_follows', 'follower_id')),
    _stat('Followers', _followers, () => _openList('Followers', 'fresh_live_follows', 'following_id')),
    _stat('Visitors', _visitors, () => _openList('Visitors', 'fresh_live_profile_visits', 'profile_id')),
  ]));

  Widget _stat(String title, int value, VoidCallback action) => Expanded(child: InkWell(onTap: action, child: Column(children: [Text('$value', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF203B60))), const SizedBox(height: 4), Text(title, style: const TextStyle(fontSize: 11, color: Color(0xFF71839B), fontWeight: FontWeight.w600))])));

  Widget _walletCard() => Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF2369C9), Color(0xFF49A5E8)]), borderRadius: BorderRadius.circular(18)), child: Row(children: [const Icon(Icons.account_balance_wallet_rounded, color: Colors.white, size: 30), const SizedBox(width: 12), const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('COIN BALANCE', style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w700)), Text('My Wallet', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800))])), Text('$_coins', style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900))]));

  BoxDecoration _cardDecoration() => BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), boxShadow: [BoxShadow(color: Colors.blue.withOpacity(.05), blurRadius: 14, offset: const Offset(0, 5))]);
  Widget _sectionTitle(String title) => Padding(padding: const EdgeInsets.only(left: 3, bottom: 10), child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF203B60))));

  Widget _actionGrid(List<_ActionData> actions) => Container(padding: const EdgeInsets.all(12), decoration: _cardDecoration(), child: GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: actions.length, gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, childAspectRatio: 1.2), itemBuilder: (context, index) { final a = actions[index]; return InkWell(onTap: a.action, borderRadius: BorderRadius.circular(14), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Container(width: 43, height: 43, decoration: BoxDecoration(color: a.color.withOpacity(.12), shape: BoxShape.circle), child: Icon(a.icon, color: a.color, size: 23)), const SizedBox(height: 7), Text(a.title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFF40536D)))])); }));

  Widget _menuTile(IconData icon, String title, VoidCallback action) => Container(margin: const EdgeInsets.only(bottom: 8), decoration: _cardDecoration(), child: ListTile(leading: Icon(icon, color: const Color(0xFF2878E5)), title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF334A68))), trailing: const Icon(Icons.chevron_right, color: Color(0xFF8A9BB0)), onTap: action));

  Future<void> _openList(String title, String table, String column) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => _SimpleDataPage(title: title, table: table, userColumn: column, emptyText: 'No $title yet.')));
  }
}

class _ActionData {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback action;
  const _ActionData(this.title, this.icon, this.color, this.action);
}

class _SimpleDataPage extends StatefulWidget {
  final String title;
  final String table;
  final String userColumn;
  final String emptyText;
  final String? actionLabel;
  final VoidCallback? onAction;
  const _SimpleDataPage({required this.title, required this.table, required this.userColumn, required this.emptyText, this.actionLabel, this.onAction});
  @override
  State<_SimpleDataPage> createState() => _SimpleDataPageState();
}

class _SimpleDataPageState extends State<_SimpleDataPage> {
  final SupabaseClient _db = Supabase.instance.client;
  bool _loading = true;
  List<Map<String, dynamic>> _rows = [];
  @override
  void initState() { super.initState(); _load(); }
  Future<void> _load() async {
    try {
      final user = _db.auth.currentUser;
      if (user == null) return;
      final rows = await _db.from(widget.table).select().eq(widget.userColumn, user.id).order('created_at', ascending: false).limit(100);
      if (mounted) setState(() { _rows = List<Map<String, dynamic>>.from(rows); _loading = false; });
    } catch (e) { if (mounted) setState(() => _loading = false); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(backgroundColor: const Color(0xFFF2F7FD), appBar: AppBar(title: Text(widget.title), backgroundColor: Colors.white, foregroundColor: const Color(0xFF203B60)), body: _loading ? const Center(child: CircularProgressIndicator()) : RefreshIndicator(onRefresh: _load, child: ListView(padding: const EdgeInsets.all(16), children: [if (widget.actionLabel != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: FilledButton(onPressed: widget.onAction, child: Text(widget.actionLabel!))), if (_rows.isEmpty) Padding(padding: const EdgeInsets.only(top: 70), child: Center(child: Text(widget.emptyText, style: const TextStyle(color: Colors.blueGrey)))) else ..._rows.map((row) => Card(child: ListTile(leading: const CircleAvatar(child: Icon(Icons.person)), title: Text((row['name'] ?? row['title'] ?? row['status'] ?? row['user_id'] ?? 'Activity').toString()), subtitle: Text((row['created_at'] ?? row['joined_at'] ?? '').toString()))))])));
}
