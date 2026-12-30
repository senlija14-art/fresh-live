Dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../services/room_data_service.dart';
import '../room/room_screen.dart';
import '../wallet/wallet_screen.dart';
import '../vip/vip_screen.dart';
import '../settings/settings_screen.dart';
import 'edit_profile_screen.dart';
import 'item_bag_screen.dart';
import 'profile_details_screen.dart';
import 'staff_management_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final SupabaseClient _db = Supabase.instance.client;

  static const String _ownerEmail = 'taigarbd1990@gmail.com';

  static const Color _bg = Color(0xFFF3EDFF);
  static const Color _panel = Color(0xFFFFFFFF);
  static const Color _purple = Color(0xFF7041A6);
  static const Color _deepPurple = Color(0xFF43216D);
  static const Color _gold = Color(0xFFFFC857);
  static const Color _muted = Color(0xFF756987);

  Map<String, dynamic> _profile = {};

  String _publicId = '—';
  String _bio = 'Welcome to Fresh Live';
  String _country = 'Bangladesh';
  String _gender = 'Male';
  String _birthDate = 'Not selected';
  String _ownerFrameUrl = '';

  bool _loading = true;
  bool _busy = false;
  bool _isOwner = false;
  bool _isCountryManager = false;

  int _visitors = 0;
  int _following = 0;
  int _followers = 0;

  User? get _user => _db.auth.currentUser;

  String get _name =>
      (_profile['display_name'] ?? 'Fresh Live User').toString();

  String get _photo =>
      (_profile['photo_url'] ?? '').toString();

  String get _frame =>
      (_profile['selected_frame'] ?? '').toString();

  int get _coins =>
      (_profile['coin_balance'] as num?)?.toInt() ?? 0;

  int get _sending =>
      _isOwner
          ? 100
          : ((_profile['sending_level'] as num?)?.toInt() ?? 0);

  int get _receiving =>
      _isOwner
          ? 100
          : ((_profile['receiving_level'] as num?)?.toInt() ?? 0);

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = _user;

    if (user == null) {
      if (mounted) {
        setState(() => _loading = false);
      }
      return;
    }

    try {
      _isOwner =
          (user.email ?? '').toLowerCase() == _ownerEmail;

      // Country Manager যাচাই
      try {
        final managerResult =
            await _db.rpc('fresh_live_is_country_manager');

        _isCountryManager = managerResult == true;
      } catch (_) {
        _isCountryManager = false;
      }

      if (_isOwner) {
        try {
          final row = await _db
              .from('app_settings')
              .select('value')
              .eq('key', 'owner_frame_url')
              .maybeSingle();

          _ownerFrameUrl =
              (row?['value'] ?? '').toString();
        } catch (_) {
          _ownerFrameUrl = '';
        }
      }

      final metadata = user.userMetadata ?? {};

      final old = await _db
          .from('profiles')
          .select()
          .eq('user_id', user.id)
          .maybeSingle();

      Map<String, dynamic> profile;

      if (old == null) {
        profile = Map<String, dynamic>.from(
          await _db.from('profiles').upsert({
            'user_id': user.id,
            'display_name':
                metadata['full_name'] ??
                metadata['name'] ??
                user.email?.split('@').first ??
                'Fresh Live User',
            'photo_url':
                metadata['avatar_url'] ??
                metadata['picture'] ??
                '',
            'coin_balance': 100000,
            'level': _isOwner ? 100 : 0,
            'sending_level': _isOwner ? 100 : 0,
            'receiving_level': _isOwner ? 100 : 0,
            'selected_frame': '',
          }, onConflict: 'user_id').select().single(),
        );
      } else {
        profile = Map<String, dynamic>.from(old);
      }

      final idRow = await _db
          .from('user_public_ids')
          .select('public_id')
          .eq('user_id', user.id)
          .maybeSingle();

      final counts = await Future.wait([
        _db
            .from('user_follows')
            .select('id')
            .eq('follower_id', user.id),

        _db
            .from('user_follows')
            .select('id')
            .eq('following_id', user.id),

        _db
            .from('fresh_live_profile_visits')
            .select('id')
            .eq('profile_id', user.id),
      ]);

      if (!mounted) return;

      setState(() {
        _profile = profile;

        _publicId =
            idRow?['public_id']?.toString() ?? '—';

        _following = (counts[0] as List).length;
        _followers = (counts[1] as List).length;
        _visitors = (counts[2] as List).length;

        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
      }

      _message('প্রোফাইল লোড হয়নি: $e');
    }
  }

  void _message(String value) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  Future<void> _openProfileDetails() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileDetailsScreen(
          name: _name,
          photoUrl: _photo,
          publicId: _publicId,
          country: _country,
          gender: _gender,
          visitors: _visitors,
          following: _following,
          followers: _followers,
          vipLevel: 0,
          sendingLevel: _sending,
          receivingLevel: _receiving,
          isOwner: _isOwner,
          selectedFrame: _frame,
        ),
      ),
    );
  }

  Future<void> _editProfile() async {
    final result =
        await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(
          name: _name,
          bio: _bio,
          country: _country,
          gender: _gender,
          birthDate: _birthDate,
          photoUrl: _photo,
        ),
      ),
    );

    if (result == null || _user == null) return;

    try {
      await _db.from('profiles').update({
        'display_name': result['name'] ?? _name,
        'photo_url': result['photoUrl'] ?? _photo,
      }).eq('user_id', _user!.id);

      setState(() {
        _bio = (result['bio'] ?? _bio).toString();
        _country = (result['country'] ?? _country).toString();
        _gender = (result['gender'] ?? _gender).toString();
        _birthDate =
            (result['birthDate'] ?? _birthDate).toString();
      });

      await _loadProfile();
    } catch (e) {
      _message('প্রোফাইল সেভ হয়নি: $e');
    }
  }

  void _showPhoto() {
    if (_photo.isEmpty) {
      _message(
        'প্রোফাইল ছবি এখনো সেট করা হয়নি। Edit থেকে ছবি যোগ করুন।',
      );
      return;
    }

    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(18),
        child: GestureDetector(
          onTap: () => Navigator.pop(ctx),
          child: InteractiveViewer(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.network(
                _photo,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) =>
                    const SizedBox(
                  height: 220,
                  child: Center(
                    child: Icon(
                      Icons.broken_image,
                      color: Colors.white,
                      size: 50,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _copyId() async {
    await Clipboard.setData(
      ClipboardData(text: _publicId),
    );

    _message('Public ID কপি হয়েছে');
  }

  Future<void> _openBag() async {
    final selected = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => ItemBagScreen(
          currentFrame: _frame,
        ),
      ),
    );

    if (selected != null && mounted) {
      setState(() {
        _profile['selected_frame'] = selected;
      });
    }

    await _loadProfile();
  }

  Future<void> _openWallet() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const WalletScreen(),
      ),
    );

    await _loadProfile();
  }

  Future<void> _openVip() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const VipScreen(),
      ),
    );
  }

  Future<void> _openSettings() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const SettingsScreen(),
      ),
    );
  }

  // Staff Management Screen
  Future<void> _openStaffManagement() async {
    if (!_isOwner && !_isCountryManager) {
      _message('আপনার এই প্যানেল ব্যবহারের অনুমতি নেই।');
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const StaffManagementScreen(),
      ),
    );
  }

  Future<void> _claimReward() async {
    if (_busy) return;

    setState(() => _busy = true);

    try {
      final result =
          await _db.rpc('fresh_live_claim_daily_reward');

      final data =
          result is List && result.isNotEmpty
              ? result.first
              : result;

      final amount =
          data is Map ? data['amount'] : null;

      _message(
        amount == null
            ? 'Reward claim সম্পন্ন হয়েছে।'
            : '$amount Coins পেয়েছেন।',
      );

      await _loadProfile();
    } catch (e) {
      _message('Reward নেওয়া যায়নি: $e');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _openPeople(bool followers) async {
    final user = _user;
    if (user == null) return;

    try {
      final rows = followers
          ? await RoomDataService.instance.getFollowers(user.id)
          : await RoomDataService.instance.getFollowing(user.id);

      final ids = rows
          .map(
            (r) => (r[
              followers ? 'follower_id' : 'following_id'
            ] ?? '').toString(),
          )
          .where((e) => e.isNotEmpty)
          .toList();

      final profiles =
          await RoomDataService.instance.getProfiles(ids);

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => _PeopleListPage(
            title: followers ? 'Followers' : 'Following',
            people: ids
                .map(
                  (id) =>
                      profiles[id] ??
                      {
                        'user_id': id,
                        'display_name': 'Fresh Live User',
                      },
                )
                .toList(),
            onFollow: _toggleFollow,
          ),
        ),
      );

      await _loadProfile();
    } catch (e) {
      _message('তালিকা লোড হয়নি: $e');
    }
  }

  Future<void> _openVisitors() async {
    final user = _user;
    if (user == null) return;

    try {
      final rows = await _db
          .from('fresh_live_profile_visits')
          .select('visitor_id,created_at')
          .eq('profile_id', user.id)
          .order('created_at', ascending: false)
          .limit(100);

      final ids = rows
          .map((r) => (r['visitor_id'] ?? '').toString())
          .where((e) => e.isNotEmpty)
          .toSet()
          .toList();

      final profiles =
          await RoomDataService.instance.getProfiles(ids);

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => _PeopleListPage(
            title: 'Visitors',
            people: ids
                .map(
                  (id) =>
                      profiles[id] ??
                      {
                        'user_id': id,
                        'display_name': 'Fresh Live User',
                      },
                )
                .toList(),
            onFollow: _toggleFollow,
          ),
        ),
      );
    } catch (e) {
      _message('Visitors লোড হয়নি: $e');
    }
  }

  Future<void> _toggleFollow(
    String id,
    bool isFollowing,
  ) async {
    try {
      if (isFollowing) {
        await RoomDataService.instance.unfollowUser(id);
      } else {
        await RoomDataService.instance.followUser(id);
      }

      await _loadProfile();
    } catch (e) {
      _message('Follow পরিবর্তন হয়নি: $e');
    }
  }

  Future<void> _openFamily() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const _FamilyPage(),
      ),
    );
  }

  Future<void> _openCp() async {
    final controller = TextEditingController();

    final id = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('CP Center'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Partner Public ID',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(ctx, controller.text.trim()),
            child: const Text('Send Request'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (id == null || id.isEmpty || _user == null) return;

    try {
      final target = await _db
          .from('user_public_ids')
          .select('user_id')
          .eq('public_id', id)
          .maybeSingle();

      final targetId =
          target?['user_id']?.toString();

      if (targetId == null || targetId == _user!.id) {
        _message('সঠিক Partner Public ID পাওয়া যায়নি।');
        return;
      }

      await _db.from('fresh_live_cp_requests').insert({
        'sender_id': _user!.id,
        'receiver_id': targetId,
        'status': 'pending',
      });

      _message('CP Request পাঠানো হয়েছে।');
    } catch (e) {
      _message('CP Request পাঠানো যায়নি: $e');
    }
  }

  Future<void> _openMyRoom() async {
    final user = _user;
    if (user == null) return;

    try {
      final room = await _db
          .from('live_rooms')
          .select('room_id,room_name,seat_count')
          .eq('owner_id', user.id)
          .maybeSingle();

      if (room == null) {
        _message(
          'আপনার নামে কোনো Live Room পাওয়া যায়নি। Home থেকে Create Room করুন।',
        );
        return;
      }

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => RoomScreen(
            roomName:
                (room['room_name'] ?? 'Fresh Live').toString(),
            roomID: (room['room_id'] ?? '').toString(),
            seatCount:
                (room['seat_count'] as num?)?.toInt() ?? 12,
          ),
        ),
      );
    } catch (e) {
      _message('Host Center খোলা যায়নি: $e');
    }
  }

  Future<void> _invite() async {
    final text =
        'Join me on Fresh Live! My Public ID: $_publicId';

    await Clipboard.setData(
      ClipboardData(text: text),
    );

    _message(
      'Invite message কপি হয়েছে। এখন বন্ধুদের পাঠাতে পারো।',
    );
  }

  void _contact() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Contact Fresh Live'),
        content: const SelectableText(
          'Support: support@freshlive.app\n'
          'আপনার সমস্যা লিখে এই ঠিকানায় ইমেইল পাঠান।',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _openLevel() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _LevelPage(
          sending: _sending,
          receiving: _receiving,
          main: (_profile['level'] as num?)?.toInt() ??
              (_isOwner ? 100 : 0),
        ),
      ),
    );
  }

  void _openStore() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _StorePage(
          onVip: _openVip,
          onBag: _openBag,
        ),
      ),
    );
  }

  Future<void> _signOut() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text(
          'আপনি কি অ্যাকাউন্ট থেকে বের হতে চান?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('না'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('হ্যাঁ'),
          ),
        ],
      ),
    );

    if (yes == true) {
      await _db.auth.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: _bg,
        body: Center(
          child: CircularProgressIndicator(
            color: _purple,
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: _purple,
          backgroundColor: _panel,
          onRefresh: _loadProfile,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              _header(),

              Padding(
                padding: const EdgeInsets.fromLTRB(
                  10,
                  5,
                  10,
                  14,
                ),
                child: Column(
                  children: [
                    _stats(),

                    const SizedBox(height: 9),

                    Row(
                      children: [
                        Expanded(
                          child: _vipCard(
                            'VIP',
                            const Color(0xFF7A13D8),
                            const Color(0xFFB14BFF),
                            Icons.workspace_premium,
                            _openVip,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: _vipCard(
                            'SVIP',
                            const Color(0xFFE83B62),
                            const Color(0xFFFFC45D),
                            Icons.diamond,
                            _openVip,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 8),

                    _servicePanel(
                      [
                        _Service(
                          'Wallet',
                          Icons.account_balance_wallet,
                          _openWallet,
                        ),
                        _Service(
                          'Store',
                          Icons.storefront,
                          _openStore,
                        ),
                        _Service(
                          'Bag',
                          Icons.backpack,
                          _openBag,
                        ),
                        _Service(
                          'Reward',
                          Icons.card_giftcard,
                          _claimReward,
                        ),
                      ],
                      columns: 4,
                    ),

                    const SizedBox(height: 8),

                    _servicePanel(
                      [
                        _Service(
                          'Host Center',
                          Icons.account_circle,
                          _openMyRoom,
                        ),
                        _Service(
                          'Family',
                          Icons.people_alt,
                          _openFamily,
                        ),
                        _Service(
                          'CP',
                          Icons.favorite,
                          _openCp,
                        ),
                        _Service(
                          'Brother and Sister',
                          Icons.groups_2,
                          () => _openPeople(true),
                        ),
                        _Service(
                          'Invite Friend',
                          Icons.person_add_alt_1,
                          _invite,
                        ),
                        _Service(
                          'Contact us',
                          Icons.call,
                          _contact,
                        ),
                        _Service(
                          'Level',
                          Icons.workspace_premium,
                          _openLevel,
                        ),
                        _Service(
                          'Setting',
                          Icons.settings,
                          _openSettings,
                        ),

                        // শুধু Owner এবং Country Manager দেখবে
                        if (_isOwner || _isCountryManager)
                          _Service(
                            'Management',
                            Icons.admin_panel_settings,
                            _openStaffManagement,
                          ),
                      ],
                      columns: 4,
                    ),

                    const SizedBox(height: 10),

                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'ACCOUNT',
                        style: TextStyle(
                          color: _purple,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),

                    const SizedBox(height: 3),

                    _accountTile(
                      Icons.logout,
                      'Sign Out',
                      _signOut,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return SizedBox(
      height: 246,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFFB99AE8),
                  Color(0xFF8E6AC4),
                  Color(0xFF65448F),
                ],
              ),
            ),
          ),

          Positioned.fill(
            child: CustomPaint(
              painter: _RoyalArchPainter(),
            ),
          ),

          Positioned(
            top: 2,
            right: 5,
            child: IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(
                width: 32,
                height: 32,
              ),
              onPressed: _loadProfile,
              icon: const Icon(
                Icons.refresh,
                color: Colors.white,
                size: 18,
              ),
            ),
          ),

          Positioned(
            top: 43,
            left: 0,
            right: 0,
            child: Center(
              child: GestureDetector(
                onTap: _openProfileDetails,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 96,
                      height: 96,
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _gold,
                          width: 2,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: CircleAvatar(
                        backgroundColor: _panel,
                        backgroundImage: _photo.isNotEmpty
                            ? NetworkImage(_photo)
                            : null,
                        child: _photo.isEmpty
                            ? const Icon(
                                Icons.person,
                                color: _purple,
                                size: 48,
                              )
                            : null,
                      ),
                    ),

                    if (_isOwner &&
                        _ownerFrameUrl.isNotEmpty)
                      SizedBox(
                        width: 101,
                        height: 101,
                        child: Image.network(
                          _ownerFrameUrl,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) =>
                              const SizedBox.shrink(),
                        ),
                      ),

                    if (_frame.isNotEmpty && !_isOwner)
                      const Positioned(
                        bottom: 1,
                        right: 1,
                        child: Icon(
                          Icons.auto_awesome,
                          color: _gold,
                          size: 17,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          Positioned(
            top: 145,
            left: 8,
            right: 8,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        _name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),

                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints.tightFor(
                        width: 28,
                        height: 28,
                      ),
                      onPressed: _editProfile,
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: Colors.white,
                        size: 17,
                      ),
                    ),
                  ],
                ),

                GestureDetector(
                  onTap: _copyId,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 0),
                    child: Text(
                      'ID: $_publicId  ⧉',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),

                if (_isOwner)
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Text(
                      'APPS OWNER',
                      style: TextStyle(
                        color: _gold,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stats() => Container(
        padding: const EdgeInsets.symmetric(vertical: 5),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: const Color(0xFFE2D6F2),
          ),
        ),
        child: Row(
          children: [
            _stat(
              '$_visitors',
              'Visitors',
              _openVisitors,
            ),
            _stat(
              '$_following',
              'Following',
              () => _openPeople(false),
            ),
            _stat(
              '$_followers',
              'Followers',
              () => _openPeople(true),
            ),
          ],
        ),
      );

  Widget _stat(
    String value,
    String label,
    VoidCallback onTap,
  ) =>
      Expanded(
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              vertical: 3,
            ),
            child: Column(
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: _deepPurple,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  label,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _vipCard(
    String title,
    Color first,
    Color second,
    IconData icon,
    VoidCallback onTap,
  ) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 57,
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [first, second],
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withOpacity(.5),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Icon(
                icon,
                color: Colors.white,
                size: 29,
              ),
            ],
          ),
        ),
      );

  Widget _servicePanel(
    List<_Service> services, {
    required int columns,
  }) =>
      Container(
        padding: const EdgeInsets.fromLTRB(
          4,
          6,
          4,
          5,
        ),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: const Color(0xFFE2D6F2),
          ),
        ),
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: services.length,
          gridDelegate:
              SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            mainAxisExtent: 65,
            crossAxisSpacing: 1,
            mainAxisSpacing: 1,
          ),
          itemBuilder: (context, index) {
            final item = services[index];

            return InkWell(
              onTap: item.onTap,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 1,
                  vertical: 2,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      item.icon,
                      color: _purple,
                      size: 25,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: _deepPurple,
                        fontSize: 9.5,
                        height: 1.05,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );

  Widget _accountTile(
    IconData icon,
    String title,
    VoidCallback action,
  ) =>
      Container(
        margin: const EdgeInsets.only(top: 4),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: const Color(0xFFE8DFF3),
          ),
        ),
        child: ListTile(
          dense: true,
          visualDensity: const VisualDensity(
            horizontal: 0,
            vertical: -3,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 9,
          ),
          minLeadingWidth: 25,
          minVerticalPadding: 0,
          leading: Icon(
            icon,
            color: _purple,
            size: 18,
          ),
          title: Text(
            title,
            style: const TextStyle(
              color: _deepPurple,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          trailing: const Icon(
            Icons.chevron_right,
            color: _muted,
            size: 17,
          ),
          onTap: action,
        ),
      );
}

class _Service {
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  const _Service(
    this.title,
    this.icon,
    this.onTap,
  );
}

class _RoyalArchPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gold = Paint()
      ..color = const Color(0xFFFFE3A0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final soft = Paint()
      ..color = const Color(0x66FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .7;

    final path = Path()
      ..moveTo(0, 105)
      ..quadraticBezierTo(
        size.width * .5,
        -25,
        size.width,
        105,
      );

    canvas.drawPath(path, gold);

    final inner = Path()
      ..moveTo(8, 111)
      ..quadraticBezierTo(
        size.width * .5,
        -12,
        size.width - 8,
        111,
      );

    canvas.drawPath(inner, soft);

    for (int i = 0; i < 7; i++) {
      final x = size.width * (i + 1) / 8;

      canvas.drawCircle(
        Offset(x, 15 + (i.isEven ? 8 : 0)),
        1,
        Paint()..color = const Color(0xFFFFF0C4),
      );

      canvas.drawLine(
        Offset(x, 47),
        Offset(x, 57),
        soft,
      );

      canvas.drawCircle(
        Offset(x, 59),
        2,
        Paint()..color = const Color(0xFFFFE3A0),
      );
    }

    for (int i = 0; i < 5; i++) {
      final rect = Rect.fromLTWH(
        8 + i * (size.width / 5),
        2,
        size.width / 5 - 16,
        36,
      );

      canvas.drawArc(
        rect,
        3.2,
        2.9,
        false,
        soft,
      );
    }
  }

  @override
  bool shouldRepaint(
    covariant CustomPainter oldDelegate,
  ) =>
      false;
}

class _PeopleListPage extends StatefulWidget {
  final String title;
  final List<Map<String, dynamic>> people;
  final Future<void> Function(String, bool) onFollow;

  const _PeopleListPage({
    required this.title,
    required this.people,
    required this.onFollow,
  });

  @override
  State<_PeopleListPage> createState() =>
      _PeopleListPageState();
}

class _PeopleListPageState
    extends State<_PeopleListPage> {
  final Set<String> _following = {};

  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid =
        Supabase.instance.client.auth.currentUser?.id;

    if (uid == null) {
      if (mounted) {
        setState(() => _loading = false);
      }
      return;
    }

    try {
      final rows = await Supabase.instance.client
          .from('user_follows')
          .select('following_id')
          .eq('follower_id', uid);

      if (mounted) {
        setState(() {
          _following.addAll(
            rows.map(
              (e) => e['following_id'].toString(),
            ),
          );

          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFF3EDFF),
        appBar: AppBar(
          title: Text(widget.title),
          backgroundColor: const Color(0xFF7041A6),
          foregroundColor: Colors.white,
          toolbarHeight: 42,
        ),
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(),
              )
            : widget.people.isEmpty
                ? const Center(
                    child: Text('কোনো তথ্য পাওয়া যায়নি'),
                  )
                : ListView.builder(
                    itemCount: widget.people.length,
                    itemBuilder: (context, i) {
                      final p = widget.people[i];

                      final id =
                          (p['user_id'] ?? '').toString();

                      final following =
                          _following.contains(id);

                      final photo =
                          (p['photo_url'] ?? '').toString();

                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        child: ListTile(
                          dense: true,
                          visualDensity:
                              const VisualDensity(
                            vertical: -3,
                          ),
                          leading: CircleAvatar(
                            radius: 17,
                            backgroundImage: photo.isNotEmpty
                                ? NetworkImage(photo)
                                : null,
                            child: photo.isEmpty
                                ? const Icon(
                                    Icons.person,
                                    size: 17,
                                  )
                                : null,
                          ),
                          title: Text(
                            (p['display_name'] ??
                                    'Fresh Live User')
                                .toString(),
                            style: const TextStyle(
                              fontSize: 12,
                            ),
                          ),
                          subtitle: Text(
                            'ID: ${p['public_id'] ?? '—'}',
                            style: const TextStyle(
                              fontSize: 10,
                            ),
                          ),
                          trailing: id ==
                                  Supabase.instance.client
                                      .auth.currentUser?.id
                              ? null
                              : OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    visualDensity:
                                        VisualDensity.compact,
                                    padding:
                                        const EdgeInsets.symmetric(
                                      horizontal: 9,
                                    ),
                                    minimumSize:
                                        const Size(0, 28),
                                    textStyle:
                                        const TextStyle(
                                      fontSize: 10,
                                    ),
                                  ),
                                  onPressed: () async {
                                    await widget.onFollow(
                                      id,
                                      following,
                                    );

                                    if (mounted) {
                                      setState(() {
                                        following
                                            ? _following.remove(id)
                                            : _following.add(id);
                                      });
                                    }
                                  },
                                  child: Text(
                                    following
                                        ? 'Following'
                                        : 'Follow',
                                  ),
                                ),
                        ),
                      );
                    },
                  ),
      );
}

class _FamilyPage extends StatefulWidget {
  const _FamilyPage();

  @override
  State<_FamilyPage> createState() =>
      _FamilyPageState();
}

class _FamilyPageState extends State<_FamilyPage> {
  final _db = Supabase.instance.client;

  bool _loading = true;

  List<Map<String, dynamic>> _families = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = _db.auth.currentUser?.id;

    if (uid == null) {
      if (mounted) {
        setState(() => _loading = false);
      }
      return;
    }

    try {
      final rows = await _db
          .from('fresh_live_family_members')
          .select(
            'family_id,role,joined_at,fresh_live_families(id,name,owner_id)',
          )
          .eq('user_id', uid);

      if (mounted) {
        setState(() {
          _families =
              List<Map<String, dynamic>>.from(rows);
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
      }

      _msg('Family তথ্য লোড হয়নি: $e');
    }
  }

  void _msg(String value) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(value)),
      );
    }
  }

  Future<void> _create() async {
    final c = TextEditingController();

    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create Family'),
        content: TextField(
          controller: c,
          maxLength: 40,
          decoration: const InputDecoration(
            labelText: 'Family name',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(ctx, c.text.trim()),
            child: const Text('Create'),
          ),
        ],
      ),
    );

    c.dispose();

    if (name == null || name.isEmpty) return;

    try {
      await _db.rpc(
        'fresh_live_create_family',
        params: {'p_name': name},
      );

      await _load();
    } catch (e) {
      _msg('Family তৈরি হয়নি: $e');
    }
  }

  Future<void> _join() async {
    final c = TextEditingController();

    final id = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Join Family'),
        content: TextField(
          controller: c,
          decoration: const InputDecoration(
            labelText: 'Family ID',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(ctx, c.text.trim()),
            child: const Text('Join'),
          ),
        ],
      ),
    );

    c.dispose();

    if (id == null || id.isEmpty) return;

    try {
      await _db.rpc(
        'fresh_live_join_family_v2',
        params: {'p_family_id': id},
      );

      await _load();
    } catch (e) {
      _msg('Family join হয়নি: $e');
    }
  }

  Future<void> _leave(String id) async {
    try {
      await _db.rpc(
        'fresh_live_leave_family_v2',
        params: {'p_family_id': id},
      );

      await _load();
    } catch (e) {
      _msg('Family leave হয়নি: $e');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFF3EDFF),
        appBar: AppBar(
          title: const Text('Family'),
          backgroundColor: const Color(0xFF7041A6),
          foregroundColor: Colors.white,
          toolbarHeight: 42,
        ),
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(),
              )
            : ListView(
                padding: const EdgeInsets.all(9),
                children: [
                  SizedBox(
                    height: 34,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor:
                            const Color(0xFF7041A6),
                        visualDensity:
                            VisualDensity.compact,
                        textStyle: const TextStyle(
                          fontSize: 11,
                        ),
                      ),
                      onPressed: _create,
                      icon: const Icon(
                        Icons.add,
                        size: 16,
                      ),
                      label: const Text('Create Family'),
                    ),
                  ),

                  const SizedBox(height: 5),

                  SizedBox(
                    height: 34,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        visualDensity:
                            VisualDensity.compact,
                        textStyle: const TextStyle(
                          fontSize: 11,
                        ),
                      ),
                      onPressed: _join,
                      icon: const Icon(
                        Icons.login,
                        size: 16,
                      ),
                      label: const Text('Join Family'),
                    ),
                  ),

                  const SizedBox(height: 8),

                  if (_families.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(
                        child: Text(
                          'আপনি এখনো কোনো Family-তে যুক্ত নন',
                          style: TextStyle(fontSize: 11),
                        ),
                      ),
                    )
                  else
                    ..._families.map((m) {
                      final f =
                          m['fresh_live_families'] as Map? ??
                              {};

                      final id =
                          (m['family_id'] ?? '').toString();

                      return Card(
                        margin:
                            const EdgeInsets.symmetric(
                          vertical: 3,
                        ),
                        child: ListTile(
                          dense: true,
                          visualDensity:
                              const VisualDensity(
                            vertical: -3,
                          ),
                          title: Text(
                            (f['name'] ?? 'Family')
                                .toString(),
                            style: const TextStyle(
                              fontSize: 12,
                            ),
                          ),
                          subtitle: Text(
                            'Role: ${m['role'] ?? 'member'}\n'
                            'Family ID: $id',
                            style: const TextStyle(
                              fontSize: 10,
                            ),
                          ),
                          isThreeLine: true,
                          trailing: IconButton(
                            padding: EdgeInsets.zero,
                            constraints:
                                const BoxConstraints.tightFor(
                              width: 30,
                              height: 30,
                            ),
                            onPressed: () => _leave(id),
                            icon: const Icon(
                              Icons.logout,
                              color: Colors.red,
                              size: 17,
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              ),
      );
}

class _LevelPage extends StatelessWidget {
  final int main;
  final int sending;
  final int receiving;

  const _LevelPage({
    required this.main,
    required this.sending,
    required this.receiving,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFF3EDFF),
        appBar: AppBar(
          title: const Text('Level Center'),
          backgroundColor: const Color(0xFF7041A6),
          foregroundColor: Colors.white,
          toolbarHeight: 42,
        ),
        body: ListView(
          padding: const EdgeInsets.all(9),
          children: [
            _levelCard(
              'User Level',
              main,
              Icons.workspace_premium,
            ),
            _levelCard(
              'Sending Level',
              sending,
              Icons.card_giftcard,
            ),
            _levelCard(
              'Receiving Level',
              receiving,
              Icons.redeem,
            ),
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text(
                'Level নির্ধারিত হয় অ্যাপের বর্তমান Level rules ও gift activity অনুযায়ী। এখানে কোনো Level হাতে পরিবর্তন করা হয় না।',
                style: TextStyle(
                  fontSize: 10,
                  color: Color(0xFF756987),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _levelCard(
    String title,
    int value,
    IconData icon,
  ) =>
      Card(
        margin: const EdgeInsets.symmetric(vertical: 3),
        child: ListTile(
          dense: true,
          visualDensity: const VisualDensity(
            vertical: -3,
          ),
          leading: Icon(
            icon,
            color: const Color(0xFF7041A6),
            size: 23,
          ),
          title: Text(
            title,
            style: const TextStyle(fontSize: 12),
          ),
          trailing: Text(
            'LV $value',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: Color(0xFF43216D),
            ),
          ),
        ),
      );
}

class _StorePage extends StatelessWidget {
  final VoidCallback onVip;
  final VoidCallback onBag;

  const _StorePage({
    required this.onVip,
    required this.onBag,
  });

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFF3EDFF),
        appBar: AppBar(
          title: const Text('Fresh Live Store'),
          backgroundColor: const Color(0xFF7041A6),
          foregroundColor: Colors.white,
          toolbarHeight: 42,
        ),
        body: ListView(
          padding: const EdgeInsets.all(9),
          children: [
            Card(
              margin: const EdgeInsets.symmetric(
                vertical: 3,
              ),
              child: ListTile(
                dense: true,
                visualDensity: const VisualDensity(
                  vertical: -3,
                ),
                leading: const Icon(
                  Icons.workspace_premium,
                  color: Colors.amber,
                  size: 25,
                ),
                title: const Text(
                  'VIP / SVIP',
                  style: TextStyle(fontSize: 12),
                ),
                subtitle: const Text(
                  'VIP সুবিধা ও সদস্যপদ দেখুন',
                  style: TextStyle(fontSize: 10),
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                  size: 18,
                ),
                onTap: onVip,
              ),
            ),

            Card(
              margin: const EdgeInsets.symmetric(
                vertical: 3,
              ),
              child: ListTile(
                dense: true,
                visualDensity: const VisualDensity(
                  vertical: -3,
                ),
                leading: const Icon(
                  Icons.inventory_2,
                  color: Colors.teal,
                  size: 25,
                ),
                title: const Text(
                  'Frames & Items',
                  style: TextStyle(fontSize: 12),
                ),
                subtitle: const Text(
                  'আপনার Item Bag থেকে উপলব্ধ Frame দেখুন',
                  style: TextStyle(fontSize: 10),
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                  size: 18,
                ),
                onTap: onBag,
              ),
            ),

            const Padding(
              padding: EdgeInsets.all(8),
              child: Text(
                'নতুন পণ্য কেনা বা Coin দিয়ে কেনাকাটা চালু করতে Store inventory, price এবং secure purchase RPC/backend যুক্ত করতে হবে। এই স্ক্রিন কোনো ভুয়া purchase করবে না.',
                style: TextStyle(
                  fontSize: 10,
                  color: Color(0xFF756987),
                ),
              ),
            ),
          ],
        ),
      );
}
