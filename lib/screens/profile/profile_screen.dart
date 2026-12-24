import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../services/room_data_service.dart';
import '../room/room_screen.dart';
import 'edit_profile_screen.dart';
import 'item_bag_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final SupabaseClient _db = Supabase.instance.client;
  static const String _ownerEmail = 'taigarbd1990@gmail.com';
  static const Color _green = Color(0xFF008B45);
  static const Color _dark = Color(0xFF003D25);
  static const Color _gold = Color(0xFFFFD45C);

  Map<String, dynamic> _profile = {};
  String _publicId = '—';
  String _bio = 'Welcome to Fresh Live';
  String _country = 'Bangladesh';
  String _gender = 'Male';
  String _birthDate = 'Not selected';
  bool _loading = true;
  bool _busy = false;
  int _following = 0;
  int _followers = 0;
  int _visitors = 0;
  int _sentCoins = 0;
  int _receivedCoins = 0;
  bool _isOwner = false;
  String _ownerFrameUrl = '';

  User? get _user => _db.auth.currentUser;
  String get _name => (_profile['display_name'] ?? 'Fresh Live User').toString();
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
      _isOwner = (user.email ?? '').toLowerCase() == _ownerEmail;
      if (_isOwner) {
        try {
          final setting = await _db.from('app_settings').select('value').eq('key', 'owner_frame_url').maybeSingle();
          _ownerFrameUrl = (setting?['value'] ?? '').toString();
        } catch (_) { _ownerFrameUrl = ''; }
      }
      final metadata = user.userMetadata ?? {};
      final existing = await _db.from('profiles').select().eq('user_id', user.id).maybeSingle();
      Map<String, dynamic> profile;
      if (existing == null) {
        profile = Map<String, dynamic>.from(await _db.from('profiles').upsert({
          'user_id': user.id,
          'display_name': metadata['full_name'] ?? metadata['name'] ?? user.email?.split('@').first ?? 'Fresh Live User',
          'photo_url': metadata['avatar_url'] ?? metadata['picture'] ?? '',
          'coin_balance': 100000,
          'level': _isOwner ? 100 : 0,
          'sending_level': _isOwner ? 100 : 0,
          'receiving_level': _isOwner ? 100 : 0,
          'total_sent_coins': 0,
          'total_received_coins': 0,
          'selected_frame': '',
        }, onConflict: 'user_id').select().single());
      } else {
        profile = Map<String, dynamic>.from(existing);
      }
      final idRow = await _db.from('user_public_ids').select('public_id').eq('user_id', user.id).maybeSingle();
      final results = await Future.wait([
        _db.from('user_follows').select('id').eq('follower_id', user.id),
        _db.from('user_follows').select('id').eq('following_id', user.id),
        _db.from('fresh_live_profile_visits').select('id').eq('profile_id', user.id),
      ]);
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _publicId = idRow?['public_id']?.toString() ?? '—';
        _following = (results[0] as List).length;
        _followers = (results[1] as List).length;
        _visitors = (results[2] as List).length;
        _sentCoins = (profile['total_sent_coins'] as num?)?.toInt() ?? 0;
        _receivedCoins = (profile['total_received_coins'] as num?)?.toInt() ?? 0;
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
      _message('প্রোফাইল লোড হয়নি: $e');
    }
  }

  void _message(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _editProfile() async {
    final result = await Navigator.push<Map<String, dynamic>>(context, MaterialPageRoute(builder: (_) => EditProfileScreen(
      name: _name, bio: _bio, country: _country, gender: _gender,
      birthDate: _birthDate, photoUrl: _photo,
    )));
    if (result == null || _user == null) return;
    try {
      await _db.from('profiles').update({
        'display_name': result['name'] ?? _name,
        'photo_url': result['photoUrl'] ?? _photo,
      }).eq('user_id', _user!.id);
      if (!mounted) return;
      setState(() {
        _bio = (result['bio'] ?? _bio).toString();
        _country = (result['country'] ?? _country).toString();
        _gender = (result['gender'] ?? _gender).toString();
        _birthDate = (result['birthDate'] ?? _birthDate).toString();
      });
      await _loadProfile();
    } catch (e) { _message('প্রোফাইল সেভ হয়নি: $e'); }
  }

  Future<void> _openItemBag() async {
    final selected = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => ItemBagScreen(currentFrame: _frame)));
    if (selected != null && mounted) setState(() => _profile['selected_frame'] = selected);
    await _loadProfile();
  }

  Future<void> _copyId() async {
    await Clipboard.setData(ClipboardData(text: _publicId));
    _message('Public ID কপি হয়েছে');
  }

  Future<void> _claimReward() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final result = await _db.rpc('fresh_live_claim_daily_reward');
      final data = result is List && result.isNotEmpty ? result.first : result;
      final amount = data is Map ? data['amount'] : null;
      _message(amount == null ? 'আজকের Reward নেওয়া হয়েছে।' : '$amount Coins পেয়েছেন।');
      await _loadProfile();
    } catch (e) { _message('আজকের Reward নেওয়া যায়নি: $e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }

  Future<void> _openFollowList(bool followers) async {
    final user = _user;
    if (user == null) return;
    try {
      final rows = followers
          ? await RoomDataService.instance.getFollowers(user.id)
          : await RoomDataService.instance.getFollowing(user.id);
      final ids = rows.map((r) => (r[followers ? 'follower_id' : 'following_id'] ?? '').toString()).where((e) => e.isNotEmpty).toList();
      final profiles = await RoomDataService.instance.getProfiles(ids);
      if (!mounted) return;
      await Navigator.push(context, MaterialPageRoute(builder: (_) => _PeoplePage(
        title: followers ? 'Followers' : 'Following',
        people: ids.map((id) => profiles[id] ?? {'user_id': id, 'display_name': 'Fresh Live User'}).toList(),
        onFollow: _toggleFollow,
      )));
    } catch (e) { _message('তালিকা লোড হয়নি: $e'); }
  }

  Future<void> _toggleFollow(String id, bool following) async {
    try {
      if (following) { await RoomDataService.instance.unfollowUser(id); }
      else { await RoomDataService.instance.followUser(id); }
      await _loadProfile();
    } catch (e) { _message('Follow পরিবর্তন হয়নি: $e'); }
  }

  Future<void> _openVisitors() async {
    try {
      final rows = await _db.from('fresh_live_profile_visits').select('visitor_id,created_at').eq('profile_id', _user!.id).order('created_at', ascending: false).limit(100);
      final ids = rows.map((r) => (r['visitor_id'] ?? '').toString()).where((e) => e.isNotEmpty).toSet().toList();
      final profiles = await RoomDataService.instance.getProfiles(ids);
      if (!mounted) return;
      await Navigator.push(context, MaterialPageRoute(builder: (_) => _PeoplePage(title: 'Visitors', people: ids.map((id) => profiles[id] ?? {'user_id': id, 'display_name': 'Fresh Live User'}).toList(), onFollow: _toggleFollow)));
    } catch (e) { _message('Visitors লোড হয়নি: $e'); }
  }

  Future<void> _wallet() async {
    if (!mounted) return;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => _WalletPage(coins: _coins, sent: _sentCoins, received: _receivedCoins)));
    await _loadProfile();
  }

  Future<void> _family() async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => const _FamilyPage()));
  }

  Future<void> _cpCenter() async {
    final controller = TextEditingController();
    final publicId = await showDialog<String>(context: context, builder: (context) => AlertDialog(
      title: const Text('CP Center'),
      content: TextField(controller: controller, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Partner Public ID')),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Send'))],
    ));
    if (publicId == null || publicId.isEmpty || _user == null) return;
    try {
      final target = await _db.from('user_public_ids').select('user_id').eq('public_id', publicId).maybeSingle();
      final targetId = target?['user_id']?.toString();
      if (targetId == null || targetId == _user!.id) { _message('সঠিক Public ID পাওয়া যায়নি।'); return; }
      await _db.from('fresh_live_cp_requests').insert({'sender_id': _user!.id, 'receiver_id': targetId, 'status': 'pending'});
      _message('CP Request পাঠানো হয়েছে।');
    } catch (e) { _message('CP Request পাঠানো যায়নি: $e'); }
  }

  Future<void> _vipCenter() async {
    if (_user == null) return;
    try {
      final old = await _db.from('fresh_live_vip_requests').select('id,status').eq('user_id', _user!.id).eq('status', 'pending').maybeSingle();
      if (old != null) { _message('আপনার VIP Request আগেই Pending আছে।'); return; }
      await _db.from('fresh_live_vip_requests').insert({'user_id': _user!.id, 'status': 'pending'});
      _message('VIP Request পাঠানো হয়েছে।');
    } catch (e) { _message('VIP Request পাঠানো যায়নি: $e'); }
  }

  Future<void> _myRoom() async {
    if (_user == null) return;
    try {
      final room = await _db.from('live_rooms').select('room_id,room_name,seat_count').eq('owner_id', _user!.id).maybeSingle();
      if (room == null) { _message('আপনার নামে কোনো Room পাওয়া যায়নি।'); return; }
      await Navigator.push(context, MaterialPageRoute(builder: (_) => RoomScreen(
        roomName: (room['room_name'] ?? 'Fresh Live').toString(),
        roomID: (room['room_id'] ?? '').toString(),
        seatCount: (room['seat_count'] as num?)?.toInt() ?? 12,
      )));
    } catch (e) { _message('My Room খোলা যায়নি: $e'); }
  }

  Future<void> _signOut() async {
    final yes = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('Sign Out'), content: const Text('আপনি কি অ্যাকাউন্ট থেকে বের হতে চান?'),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('না')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('হ্যাঁ'))],
    ));
    if (yes == true) await _db.auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F7FD),
      body: SafeArea(child: _loading
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(onRefresh: _loadProfile, child: ListView(padding: const EdgeInsets.fromLTRB(15, 12, 15, 24), children: [
          Row(children: [const Expanded(child: Text('My Profile', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: _dark))), IconButton(onPressed: _loadProfile, icon: const Icon(Icons.refresh, color: _green))]),
          _profileCard(), const SizedBox(height: 13), _statsCard(), const SizedBox(height: 13), _walletCard(),
          const SizedBox(height: 18), _heading('My Services'),
          _grid([
            _Action('Daily Rewards', Icons.card_giftcard, const Color(0xFFFFA726), _claimReward),
            _Action('My Family', Icons.groups, const Color(0xFF7C4DFF), _family),
            _Action('Item Bag', Icons.inventory_2, const Color(0xFF00A896), _openItemBag),
            _Action('CP Center', Icons.favorite, const Color(0xFFE84A75), _cpCenter),
            _Action('VIP Center', Icons.workspace_premium, const Color(0xFFFFB300), _vipCenter),
            _Action('Visitors', Icons.visibility, const Color(0xFF3996C8), _openVisitors),
          ]),
          const SizedBox(height: 16), _heading('Account'),
          _tile(Icons.edit, 'Edit Profile', _editProfile),
          _tile(Icons.account_balance_wallet, 'My Wallet & Earnings', _wallet),
          _tile(Icons.home_work, 'My Room', _myRoom),
          _tile(Icons.copy, 'Copy Public ID', _copyId),
          _tile(Icons.logout, 'Sign Out', _signOut),
        ]))),
    );
  }

  Widget _profileCard() => Container(padding: const EdgeInsets.all(17), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Colors.white, Color(0xFFE3F0FF)]), borderRadius: BorderRadius.circular(22), boxShadow: [BoxShadow(color: Colors.blue.withOpacity(.08), blurRadius: 16, offset: const Offset(0, 6))]), child: Column(children: [
    Row(children: [
      Stack(alignment: Alignment.center, children: [Container(width: 88, height: 88, padding: const EdgeInsets.all(3), decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: _frame.isNotEmpty || _isOwner ? _gold : _green, width: 3)), child: CircleAvatar(backgroundColor: const Color(0xFFDCEBFA), backgroundImage: _photo.isNotEmpty ? NetworkImage(_photo) : null, child: _photo.isEmpty ? const Icon(Icons.person, size: 42, color: _green) : null)), if (_isOwner && _ownerFrameUrl.isNotEmpty) Positioned.fill(child: IgnorePointer(child: Image.network(_ownerFrameUrl, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const SizedBox.shrink()))), if (_frame.isNotEmpty && !_isOwner) const Positioned(bottom: -1, child: Icon(Icons.auto_awesome, color: _gold, size: 20))]),
      const SizedBox(width: 13), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(_name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: _dark)), const SizedBox(height: 5), Text('Public ID: $_publicId', style: const TextStyle(color: Colors.blueGrey, fontSize: 12)), if (_isOwner) Container(margin: const EdgeInsets.only(top: 6), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4), decoration: BoxDecoration(color: const Color(0xFFFFE7E5), borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.red)), child: const Text('Apps Owner', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w900, fontSize: 11)))])), IconButton(onPressed: _editProfile, icon: const Icon(Icons.edit, color: _green)),
    ]), const SizedBox(height: 16), Row(children: [Expanded(child: _level('SENDING LEVEL', _sending)), const SizedBox(width: 9), Expanded(child: _level('RECEIVING LEVEL', _receiving))]),
  ]));

  Widget _level(String title, int level) => Container(padding: const EdgeInsets.symmetric(vertical: 10), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)), child: Column(children: [Text(title, style: const TextStyle(fontSize: 9, color: Colors.blueGrey, fontWeight: FontWeight.w800)), const SizedBox(height: 4), Text('LV $level', style: const TextStyle(fontSize: 17, color: _green, fontWeight: FontWeight.w900))]));
  Widget _statsCard() => Container(padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 5), decoration: _decoration(), child: Row(children: [_stat('Following', _following, () => _openFollowList(false)), _stat('Followers', _followers, () => _openFollowList(true)), _stat('Visitors', _visitors, _openVisitors)]));
  Widget _stat(String label, int value, VoidCallback tap) => Expanded(child: InkWell(onTap: tap, child: Column(children: [Text('$value', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: _dark)), const SizedBox(height: 3), Text(label, style: const TextStyle(fontSize: 10, color: Colors.blueGrey))])));
  Widget _walletCard() => InkWell(onTap: _wallet, borderRadius: BorderRadius.circular(18), child: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF2369C9), Color(0xFF49A5E8)]), borderRadius: BorderRadius.circular(18)), child: Row(children: [const Icon(Icons.account_balance_wallet, color: Colors.white, size: 30), const SizedBox(width: 12), const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('COIN BALANCE', style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w800)), Text('My Wallet', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w900))])), Text(_coins.toString(), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900))])));
  Widget _heading(String s) => Padding(padding: const EdgeInsets.only(left: 3, bottom: 9), child: Text(s, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: _dark)));
  Widget _grid(List<_Action> actions) => Container(padding: const EdgeInsets.all(11), decoration: _decoration(), child: GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: actions.length, gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, childAspectRatio: 1.18), itemBuilder: (context, i) { final a = actions[i]; return InkWell(onTap: a.action, borderRadius: BorderRadius.circular(13), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Container(width: 43, height: 43, decoration: BoxDecoration(color: a.color.withOpacity(.13), shape: BoxShape.circle), child: Icon(a.icon, color: a.color, size: 23)), const SizedBox(height: 7), Text(a.title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: Color(0xFF40536D)))])); }));
  Widget _tile(IconData icon, String title, VoidCallback action) => Container(margin: const EdgeInsets.only(bottom: 8), decoration: _decoration(), child: ListTile(leading: Icon(icon, color: _green), title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, color: _dark)), trailing: const Icon(Icons.chevron_right, color: Colors.blueGrey), onTap: action));
  BoxDecoration _decoration() => BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(17), boxShadow: [BoxShadow(color: Colors.blue.withOpacity(.05), blurRadius: 12, offset: const Offset(0, 4))]);
}

class _Action { final String title; final IconData icon; final Color color; final VoidCallback action; const _Action(this.title, this.icon, this.color, this.action); }

class _PeoplePage extends StatefulWidget {
  final String title; final List<Map<String, dynamic>> people; final Future<void> Function(String, bool) onFollow;
  const _PeoplePage({required this.title, required this.people, required this.onFollow});
  @override State<_PeoplePage> createState() => _PeoplePageState();
}
class _PeoplePageState extends State<_PeoplePage> {
  final Set<String> _following = {};
  bool _loading = true;
  @override void initState() { super.initState(); _load(); }
  Future<void> _load() async { final uid = Supabase.instance.client.auth.currentUser?.id; if (uid == null) return; try { final rows = await Supabase.instance.client.from('user_follows').select('following_id').eq('follower_id', uid); if (mounted) setState(() { _following.addAll(rows.map((e) => e['following_id'].toString())); _loading = false; }); } catch (_) { if (mounted) setState(() => _loading = false); } }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(widget.title)), body: _loading ? const Center(child: CircularProgressIndicator()) : widget.people.isEmpty ? const Center(child: Text('কোনো তথ্য নেই')) : ListView.builder(itemCount: widget.people.length, itemBuilder: (context, i) { final p = widget.people[i]; final id = p['user_id'].toString(); final mine = id == Supabase.instance.client.auth.currentUser?.id; final following = _following.contains(id); return ListTile(leading: CircleAvatar(backgroundImage: (p['photo_url'] ?? '').toString().isNotEmpty ? NetworkImage(p['photo_url'].toString()) : null, child: (p['photo_url'] ?? '').toString().isEmpty ? const Icon(Icons.person) : null), title: Text((p['display_name'] ?? 'Fresh Live User').toString()), subtitle: Text('ID: ${(p['public_id'] ?? '—')}'), trailing: mine ? null : OutlinedButton(onPressed: () async { await widget.onFollow(id, following); if (mounted) setState(() { if (following) { _following.remove(id); } else { _following.add(id); } }); }, child: Text(following ? 'Following' : 'Follow'))); }));
}

class _WalletPage extends StatelessWidget {
  final int coins; final int sent; final int received;
  const _WalletPage({required this.coins, required this.sent, required this.received});
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('My Wallet')), body: ListView(padding: const EdgeInsets.all(16), children: [Card(child: ListTile(leading: const Icon(Icons.monetization_on, color: Colors.amber), title: const Text('Coin Balance'), trailing: Text('$coins', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)))), Card(child: ListTile(leading: const Icon(Icons.call_made), title: const Text('Total Sent Gifts'), trailing: Text('$sent'))), Card(child: ListTile(leading: const Icon(Icons.call_received), title: const Text('Total Received Gifts'), trailing: Text('$received'))), const Padding(padding: EdgeInsets.all(12), child: Text('Coin top-up ও cash withdrawal সিস্টেমে payment gateway/admin approval যুক্ত না থাকলে এখানে লেনদেন করা যাবে না।'))]));
}

class _FamilyPage extends StatefulWidget { const _FamilyPage(); @override State<_FamilyPage> createState() => _FamilyPageState(); }
class _FamilyPageState extends State<_FamilyPage> {
  final _db = Supabase.instance.client; bool _loading = true; List<Map<String, dynamic>> _memberships = [];
  @override void initState() { super.initState(); _load(); }
  Future<void> _load() async { final uid = _db.auth.currentUser?.id; if (uid == null) return; try { final rows = await _db.from('fresh_live_family_members').select('family_id,role,joined_at,fresh_live_families(id,name,owner_id)').eq('user_id', uid); if (mounted) setState(() { _memberships = List<Map<String,dynamic>>.from(rows); _loading = false; }); } catch (e) { if (mounted) setState(() => _loading = false); ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Family load failed: $e'))); } }
  Future<void> _create() async { final c = TextEditingController(); final name = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(title: const Text('Create Family'), content: TextField(controller: c, maxLength: 40, decoration: const InputDecoration(labelText: 'Family name')), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Create'))])); if (name == null || name.isEmpty) return; try { await _db.rpc('fresh_live_create_family', params: {'p_name': name}); await _load(); } catch (e) { _msg('Family তৈরি হয়নি: $e'); } }
  Future<void> _join() async { final c = TextEditingController(); final id = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(title: const Text('Join Family'), content: TextField(controller: c, decoration: const InputDecoration(labelText: 'Family ID')), actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Join'))])); if (id == null || id.isEmpty) return; try { await _db.rpc('fresh_live_join_family_v2', params: {'p_family_id': id}); await _load(); } catch (e) { _msg('Family join হয়নি: $e'); } }
  Future<void> _leave(String id) async { try { await _db.rpc('fresh_live_leave_family_v2', params: {'p_family_id': id}); await _load(); } catch (e) { _msg('Family leave হয়নি: $e'); } }
  void _msg(String s) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s))); }
  @override Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('My Family')), body: _loading ? const Center(child: CircularProgressIndicator()) : ListView(padding: const EdgeInsets.all(16), children: [FilledButton.icon(onPressed: _create, icon: const Icon(Icons.add), label: const Text('Create Family')), const SizedBox(height: 8), OutlinedButton.icon(onPressed: _join, icon: const Icon(Icons.login), label: const Text('Join Family')), const SizedBox(height: 14), if (_memberships.isEmpty) const Center(child: Padding(padding: EdgeInsets.all(30), child: Text('আপনি কোনো Family-তে নেই'))) else ..._memberships.map((m) { final f = m['fresh_live_families'] as Map? ?? {}; final id = (m['family_id'] ?? '').toString(); return Card(child: ListTile(title: Text((f['name'] ?? 'Family').toString()), subtitle: Text('Role: ${m['role'] ?? 'member'}\nFamily ID: $id'), isThreeLine: true, trailing: IconButton(onPressed: () => _leave(id), icon: const Icon(Icons.logout, color: Colors.red)))); })]));
}
