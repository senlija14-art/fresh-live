
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../bag/item_bag_screen.dart';
import 'edit_profile_screen.dart';
import 'level_details_screen.dart';
import '../store/store_screen.dart';
import '../wallet/wallet_screen.dart';
import 'owner_control_center_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const Color purple = Color(0xFF31004F);
  static const Color deepPurple = Color(0xFF180027);
  static const Color gold = Color(0xFFFFD45C);
  static const Color aqua = Color(0xFF20D9D0);
  static const Color white = Colors.white;

  static const double profilePhotoSize = 88;
  static const double profileFrameSize = 124;

  final SupabaseClient client = Supabase.instance.client;

  bool loading = true;
  bool isAppOwner = false;
  String? error;

  Map<String, dynamic> profile = {};

  String loadedPublicId = '';
  String selectedFrameUrl = '';

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  int number(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  Future<void> loadProfile() async {
    if (!mounted) return;

    setState(() {
      loading = true;
      error = null;
    });

    try {
      final user = client.auth.currentUser;

      if (user == null) {
        throw Exception('Please sign in again.');
      }

      Map<String, dynamic> result = {};

      final profileData = await client
          .from('profiles')
          .select()
          .eq('user_id', user.id)
          .maybeSingle();

      if (profileData != null) {
        result = Map<String, dynamic>.from(profileData);
      }

      String frameUrl = '';

      final selectedFrameId =
          (result['selected_frame'] ?? '').toString().trim();

      if (selectedFrameId.isNotEmpty) {
        try {
          final frameData = await client
              .from('profile_frames')
              .select('image_url,is_active')
              .eq('id', selectedFrameId)
              .maybeSingle();

          if (frameData != null &&
              frameData['is_active'] == true) {
            frameUrl =
                (frameData['image_url'] ?? '').toString().trim();
          }
        } catch (_) {
          frameUrl = '';
        }
      }

      String existingId = '';

      try {
        final idData = await client
            .from('user_public_ids')
            .select('public_id')
            .eq('user_id', user.id)
            .maybeSingle();

        if (idData != null) {
          existingId =
              (idData['public_id'] ?? '').toString().trim();
        }
      } catch (_) {
        // Use the existing profile public ID if available.
      }

      if (existingId.isEmpty) {
        existingId =
            (result['public_id'] ?? '').toString().trim();
      }

      if (existingId.isEmpty) {
        existingId =
            (user.userMetadata?['public_id'] ?? '')
                .toString()
                .trim();
      }

      bool ownerStatus = false;

      try {
        ownerStatus = await client.rpc('is_app_owner') == true;
      } catch (_) {
        ownerStatus = false;
      }

      if (!mounted) return;

      setState(() {
        profile = result;
        loadedPublicId = existingId;
        isAppOwner = ownerStatus;
        selectedFrameUrl = frameUrl;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        error = e.toString();
        loading = false;
      });
    }
  }

  String get displayName {
    final name =
        (profile['display_name'] ?? '').toString().trim();

    if (name.isNotEmpty) return name;

    final metadataName =
        (client.auth.currentUser?.userMetadata?['display_name'] ?? '')
            .toString()
            .trim();

    if (metadataName.isNotEmpty) return metadataName;

    return 'Fresh Live User';
  }

  String get publicId => loadedPublicId;

  String get photoUrl =>
      (profile['photo_url'] ?? '').toString().trim();

  int get userLevel => number(profile['level']);

  int get sendingLevel =>
      number(profile['sending_level']);

  int get receivingLevel =>
      number(profile['receiving_level']);

  Future<void> copyId() async {
    if (publicId.isEmpty) {
      showInfo('Public ID', 'Your Public ID is not available.');
      return;
    }

    await Clipboard.setData(
      ClipboardData(text: publicId),
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('ID copied successfully'),
      ),
    );
  }

  Future<void> editProfile() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(
          currentName: displayName,
        ),
      ),
    );

    if (mounted) loadProfile();
  }

  Future<void> openOwnerCenter() async {
    if (!isAppOwner) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const OwnerControlCenterScreen(),
      ),
    );

    if (mounted) loadProfile();
  }

  void showInfo(String title, String message) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: purple,
        title: Text(
          title,
          style: const TextStyle(color: gold),
        ),
        content: Text(
          message,
          style: const TextStyle(color: white),
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext),
            child: const Text(
              'OK',
              style: TextStyle(color: gold),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: purple,
        title: const Text(
          'Log out',
          style: TextStyle(color: gold),
        ),
        content: const Text(
          'Are you sure you want to log out?',
          style: TextStyle(color: white),
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(dialogContext, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await client.auth.signOut();
    }
  }

  void openLevels() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => LevelDetailsScreen(
          displayName: displayName,
          photoUrl: photoUrl,
          wealthLevel: sendingLevel,
          charmLevel: receivingLevel,
          gameLevel: userLevel,
        ),
      ),
    );
  }

  Widget levelBadge(
    String label,
    int value,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 7,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            color.withOpacity(0.28),
            color.withOpacity(0.10),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color, width: 1),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.18),
            blurRadius: 7,
          ),
        ],
      ),
      child: Text(
        '$label $value',
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  // Transparent profile photo with PNG/GIF frame overlay.
  Widget profileAvatar() {
    return SizedBox(
      width: profileFrameSize,
      height: profileFrameSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Profile photo has no extra colored background.
          ClipOval(
            child: SizedBox(
              width: profilePhotoSize,
              height: profilePhotoSize,
              child: photoUrl.isNotEmpty
                  ? Image.network(
                      photoUrl,
                      width: profilePhotoSize,
                      height: profilePhotoSize,
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                      errorBuilder: (_, __, ___) {
                        return const SizedBox.expand(
                          child: ColoredBox(
                            color: Colors.transparent,
                            child: Icon(
                              Icons.person,
                              color: gold,
                              size: 48,
                            ),
                          ),
                        );
                      },
                    )
                  : const SizedBox.expand(
                      child: ColoredBox(
                        color: Colors.transparent,
                        child: Icon(
                          Icons.person,
                          color: gold,
                          size: 48,
                        ),
                      ),
                    ),
            ),
          ),

          // Transparent PNG or animated GIF frame.
          if (selectedFrameUrl.isNotEmpty)
            Positioned.fill(
              child: IgnorePointer(
                child: Image.network(
                  selectedFrameUrl,
                  width: profileFrameSize,
                  height: profileFrameSize,
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (_, __, ___) {
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget profileHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 25, 12, 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF7133A0),
            Color(0xFF40105F),
            Color(0xFF210039),
          ],
        ),
        border: Border.all(
          color: gold.withOpacity(0.8),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFB45CFF).withOpacity(0.22),
            blurRadius: 18,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        children: [
          profileAvatar(),

          const SizedBox(height: 12),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: white,
                    fontSize: 23,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              IconButton(
                onPressed: editProfile,
                icon: const Icon(
                  Icons.edit_square,
                  color: gold,
                  size: 22,
                ),
              ),
            ],
          ),

          if (isAppOwner) ...[
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 13,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFB51E36),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: gold,
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.red.withOpacity(0.35),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.verified,
                    color: gold,
                    size: 15,
                  ),
                  SizedBox(width: 5),
                  Text(
                    'Apps Owner',
                    style: TextStyle(
                      color: white,
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],

          const SizedBox(height: 8),

          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 7,
            children: [
              InkWell(
                onTap: copyId,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.20),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: gold.withOpacity(0.8),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'ID: ',
                        style: TextStyle(
                          color: gold,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        publicId.isEmpty
                            ? 'Not available'
                            : publicId,
                        style: const TextStyle(
                          color: white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Icon(
                        Icons.copy,
                        color: gold,
                        size: 13,
                      ),
                    ],
                  ),
                ),
              ),
              levelBadge('LV', userLevel, gold),
              levelBadge(
                'SEND',
                sendingLevel,
                const Color(0xFFFF72A8),
              ),
              levelBadge(
                'RECEIVE',
                receivingLevel,
                aqua,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget statistics() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 17),
      child: Row(
        children: [
          statItem(
            number(profile['visitor_count']).toString(),
            'Visitors',
            Icons.visibility,
          ),
          statItem(
            number(profile['following_count']).toString(),
            'Following',
            Icons.people,
          ),
          statItem(
            number(profile['followers_count']).toString(),
            'Followers',
            Icons.groups,
          ),
        ],
      ),
    );
  }

  Widget statItem(
    String value,
    String label,
    IconData icon,
  ) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: aqua, size: 21),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
              color: white,
              fontSize: 19,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: const TextStyle(
              color: white,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget membershipCard(
    String title,
    IconData icon,
    List<Color> colors,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(17),
        child: Container(
          height: 85,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            gradient: LinearGradient(colors: colors),
            border: Border.all(
              color: Colors.white.withOpacity(0.45),
            ),
            boxShadow: [
              BoxShadow(
                color: colors.first.withOpacity(0.25),
                blurRadius: 10,
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: white,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Icon(icon, color: gold, size: 39),
            ],
          ),
        ),
      ),
    );
  }

  Widget coloredShortcut(
    String title,
    IconData icon,
    List<Color> colors,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 3,
          vertical: 10,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 49,
              height: 49,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: colors,
                ),
                boxShadow: [
                  BoxShadow(
                    color: colors.first.withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Icon(
                icon,
                color: white,
                size: 27,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget shortcutGrid(List<_ProfileShortcut> items) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate:
          const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisExtent: 88,
        crossAxisSpacing: 5,
        mainAxisSpacing: 3,
      ),
      itemBuilder: (context, index) {
        final item = items[index];

        return coloredShortcut(
          item.title,
          item.icon,
          item.colors,
          item.onTap,
        );
      },
    );
  }

  Widget sectionCard(List<_ProfileShortcut> items) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 7,
        vertical: 7,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF34204C),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: const Color(0xFFB9A0D1),
          width: 1.3,
        ),
      ),
      child: shortcutGrid(items),
    );
  }

  Widget buildProfileBody() {
    return RefreshIndicator(
      color: gold,
      onRefresh: loadProfile,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 22),
        children: [
          profileHeader(),
          statistics(),

          Row(
            children: [
              membershipCard(
                'VIP',
                Icons.workspace_premium,
                const [
                  Color(0xFF7A16D4),
                  Color(0xFFB34BFF),
                ],
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const StoreScreen(),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              membershipCard(
                'SVIP',
                Icons.diamond,
                const [
                  Color(0xFFFF2929),
                  Color(0xFFFFA63C),
                ],
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const StoreScreen(),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 13),

          sectionCard([
            _ProfileShortcut(
              'Wallet',
              Icons.account_balance_wallet,
              [Color(0xFFFF5BA7), Color(0xFFFFA43D)],
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const WalletScreen(),
                ),
              ),
            ),
            _ProfileShortcut(
              'Store',
              Icons.storefront,
              [Color(0xFF36A8FF), Color(0xFF5C5BFF)],
              () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const StoreScreen(),
                ),
              ),
            ),
            _ProfileShortcut(
              'Bag',
              Icons.backpack,
              [Color(0xFFFF8B53), Color(0xFFE83C85)],
              () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ItemBagScreen(),
                  ),
                );

                if (mounted) {
                  await loadProfile();
                }
              },
            ),
            _ProfileShortcut(
              'Reward',
              Icons.card_giftcard,
              [Color(0xFFFF6A8C), Color(0xFFFFB34B)],
              () => showInfo(
                'Reward',
                'Reward details are not connected yet.',
              ),
            ),
          ]),

          const SizedBox(height: 13),

          sectionCard([
            _ProfileShortcut(
              'Host Center',
              Icons.account_circle,
              [Color(0xFF00C6C8), Color(0xFF0087D4)],
              () => showInfo(
                'Host Center',
                'Host Center is not connected yet.',
              ),
            ),
            _ProfileShortcut(
              'Family',
              Icons.people,
              [Color(0xFF00C6C8), Color(0xFF0087D4)],
              () => showInfo(
                'Family',
                'Family is not connected yet.',
              ),
            ),
            _ProfileShortcut(
              'CP',
              Icons.favorite,
              [Color(0xFF00C6C8), Color(0xFF0087D4)],
              () => showInfo(
                'CP',
                'CP is not connected yet.',
              ),
            ),
            _ProfileShortcut(
              'Brother and Sister',
              Icons.groups,
              [Color(0xFF00C6C8), Color(0xFF0087D4)],
              () => showInfo(
                'Brother and Sister',
                'This feature is not connected yet.',
              ),
            ),
            _ProfileShortcut(
              'Invite Friend',
              Icons.person_add_alt_1,
              [Color(0xFF00C6C8), Color(0xFF0087D4)],
              () => showInfo(
                'Invite Friend',
                'Invite Friend is not connected yet.',
              ),
            ),
            _ProfileShortcut(
              'Recruitment',
              Icons.person_add_alt,
              [Color(0xFF00C6C8), Color(0xFF0087D4)],
              () => showInfo(
                'Recruitment',
                'Recruitment is not connected yet.',
              ),
            ),
            _ProfileShortcut(
              'Contact Us',
              Icons.support_agent,
              [Color(0xFF00C6C8), Color(0xFF0087D4)],
              () => showInfo(
                'Contact Us',
                'Contact Us is not connected yet.',
              ),
            ),
            _ProfileShortcut(
              'Level',
              Icons.workspace_premium,
              [Color(0xFFFFC34A), Color(0xFFE66A20)],
              openLevels,
            ),
            _ProfileShortcut(
              'Settings',
              Icons.settings,
              [Color(0xFF00C6C8), Color(0xFF0087D4)],
              () => showInfo(
                'Settings',
                'Settings is not connected yet.',
              ),
            ),
            _ProfileShortcut(
              'Log out',
              Icons.logout,
              [Color(0xFFE74765), Color(0xFF92254F)],
              logout,
            ),
            if (isAppOwner)
              _ProfileShortcut(
                'Owner Control',
                Icons.admin_panel_settings,
                [Color(0xFFB51E36), Color(0xFF6D123F)],
                openOwnerCenter,
              ),
          ]),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: deepPurple,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF4B0872),
              Color(0xFF290044),
              Color(0xFF130021),
            ],
          ),
        ),
        child: SafeArea(
          child: loading
              ? const Center(
                  child: CircularProgressIndicator(
                    color: gold,
                  ),
                )
              : error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.error_outline,
                              color: gold,
                              size: 42,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: white,
                              ),
                            ),
                            const SizedBox(height: 15),
                            FilledButton(
                              onPressed: loadProfile,
                              child: const Text('Try Again'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : buildProfileBody(),
        ),
      ),
    );
  }
}

class _ProfileShortcut {
  final String title;
  final IconData icon;
  final List<Color> colors;
  final VoidCallback onTap;

  const _ProfileShortcut(
    this.title,
    this.icon,
    this.colors,
    this.onTap,
  );
}
