
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'edit_profile_screen.dart';
import '../settings/settings_screen.dart';
import '../wallet/wallet_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const Color darkGreen = Color(0xFF003D25);
  static const Color mainGreen = Color(0xFF008B45);
  static const Color brightGreen = Color(0xFF20D99A);
  static const Color gold = Color(0xFFFFD45C);
  static const Color background = Color(0xFFF3FAF5);

  String name = 'Fresh Live User';
  String bio = 'Welcome to Fresh Live';
  String country = 'Bangladesh';
  String gender = 'Male';
  String birthDate = 'Not selected';
  String photoUrl = '';
  String coverPhotoUrl = '';
  String userID = 'Loading...';

  bool uploadingCover = false;
  bool loading = true;

  final ImagePicker _imagePicker = ImagePicker();

  int sendingLevel = 0;
  int receivingLevel = 0;
  int coinBalance = 0;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  String _formatCoins(int value) {
    return value.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => ',',
    );
  }

  Future<void> _loadProfile() async {
    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;

      if (user == null) {
        if (mounted) setState(() => loading = false);
        return;
      }

      final publicIdRow = await supabase
          .from('user_public_ids')
          .select('public_id')
          .eq('user_id', user.id)
          .maybeSingle();

      userID = publicIdRow == null
          ? '—'
          : publicIdRow['public_id'].toString();

      var profile = await supabase
          .from('profiles')
          .select(
            'display_name, photo_url, cover_photo_url, coin_balance, '
            'sending_level, receiving_level',
          )
          .eq('user_id', user.id)
          .maybeSingle();

      if (profile == null) {
        final metadata = user.userMetadata ?? {};

        final displayName = (metadata['full_name'] ??
                metadata['name'] ??
                user.email?.split('@').first ??
                'Fresh Live User')
            .toString();

        final avatar = metadata['avatar_url'] ?? metadata['picture'];

        profile = await supabase
            .from('profiles')
            .upsert({
              'user_id': user.id,
              'display_name': displayName,
              'photo_url': avatar?.toString(),
              'level': 1,
              'coin_balance': 100000,
              'total_sent_coins': 0,
              'total_received_coins': 0,
              'sending_level': 0,
              'receiving_level': 0,
            }, onConflict: 'user_id')
            .select(
              'display_name, photo_url, cover_photo_url, coin_balance, '
              'sending_level, receiving_level',
            )
            .single();
      }

      if (!mounted) return;

      setState(() {
        name = (profile?['display_name'] ?? name).toString();
        photoUrl = (profile?['photo_url'] ?? '').toString();
        coverPhotoUrl =
            (profile?['cover_photo_url'] ?? '').toString();

        sendingLevel = int.tryParse(
              (profile?['sending_level'] ?? 0).toString(),
            ) ??
            0;

        receivingLevel = int.tryParse(
              (profile?['receiving_level'] ?? 0).toString(),
            ) ??
            0;

        coinBalance = int.tryParse(
              (profile?['coin_balance'] ?? 0).toString(),
            ) ??
            0;

        loading = false;
      });
    } catch (e) {
      debugPrint('Profile loading error: $e');
      if (mounted) setState(() => loading = false);
    }
  }

  // নিজের কভার ফটো বেছে আপলোড
  Future<void> _pickAndUploadCover() async {
    final user = Supabase.instance.client.auth.currentUser;

    if (user == null) {
      _showMessage('প্রথমে লগইন করুন');
      return;
    }

    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1800,
      );

      if (picked == null) return;

      if (mounted) {
        setState(() => uploadingCover = true);
      }

      final bytes = await picked.readAsBytes();

      final extension = picked.name.contains('.')
          ? picked.name.split('.').last.toLowerCase()
          : 'jpg';

      final contentType = extension == 'png'
          ? 'image/png'
          : extension == 'webp'
              ? 'image/webp'
              : 'image/jpeg';

      // প্রত্যেক ইউজারের আলাদা UUID ফোল্ডার
      final path = '${user.id}/cover.jpg';

      final storage =
          Supabase.instance.client.storage.from('cover-photos');

      await storage.uploadBinary(
        path,
        bytes,
        fileOptions: FileOptions(
          upsert: true,
          contentType: contentType,
        ),
      );

      final publicUrl = storage.getPublicUrl(path);

      await Supabase.instance.client
          .from('profiles')
          .update({
            'cover_photo_url': publicUrl,
          })
          .eq('user_id', user.id);

      if (!mounted) return;

      setState(() {
        coverPhotoUrl = publicUrl;
        uploadingCover = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('কভার ফটো সফলভাবে পরিবর্তন হয়েছে'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() => uploadingCover = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('কভার ফটো আপলোড হয়নি: $e'),
        ),
      );
    }
  }

  // নিজের প্রোফাইলের কভার ফটো
  Widget _coverPhoto() {
    return GestureDetector(
      onTap: uploadingCover ? null : _pickAndUploadCover,
      child: Container(
        height: 165,
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: const Color(0xFF064B2F),
          borderRadius: BorderRadius.circular(18),
          image: coverPhotoUrl.isNotEmpty
              ? DecorationImage(
                  image: NetworkImage(coverPhotoUrl),
                  fit: BoxFit.cover,
                )
              : null,
        ),
        child: Stack(
          children: [
            if (coverPhotoUrl.isEmpty)
              const Center(
                child: Icon(
                  Icons.image,
                  color: Colors.white54,
                  size: 48,
                ),
              ),
            Positioned(
              right: 10,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.65),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (uploadingCover)
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    else
                      const Icon(
                        Icons.camera_alt,
                        color: Colors.white,
                        size: 17,
                      ),
                    const SizedBox(width: 6),
                    Text(
                      uploadingCover
                          ? 'Uploading...'
                          : 'Change Cover',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openWallet() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const WalletScreen(),
      ),
    );

    if (mounted) {
      await _loadProfile();
    }
  }

  Future<void> _copyID() async {
    await Clipboard.setData(
      ClipboardData(text: userID),
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('User ID copied'),
      ),
    );
  }

  Future<void> _editProfile() async {
    final result = await Navigator.push<Map<String, String>>(
      context,
      MaterialPageRoute(
        builder: (context) => EditProfileScreen(
          name: name,
          bio: bio,
          country: country,
          gender: gender,
          birthDate: birthDate,
          photoUrl: photoUrl,
        ),
      ),
    );

    if (result != null && mounted) {
      setState(() {
        name = result['name'] ?? name;
        bio = result['bio'] ?? bio;
        country = result['country'] ?? country;
        gender = result['gender'] ?? gender;
        birthDate = result['birthDate'] ?? birthDate;
        photoUrl = result['photoUrl'] ?? photoUrl;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully'),
        ),
      );
    }
  }

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SettingsScreen(),
      ),
    );
  }

  void _showMessage(String title) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$title পরের ধাপে যুক্ত হবে'),
        backgroundColor: darkGreen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        title: const Text(
          'My Profile',
          style: TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: darkGreen,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFEAF8EF),
              Color(0xFFF8FCF9),
              Colors.white,
            ],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
          child: Column(
            children: [
              _coverPhoto(),
              const SizedBox(height: 10),
              _profileHeader(),
              const SizedBox(height: 13),
              _statisticsCard(),
              const SizedBox(height: 14),
              _vipBanner(),
              const SizedBox(height: 14),
              _walletCard(),
              const SizedBox(height: 14),
              _shortcutCard(),
              const SizedBox(height: 14),
              _myRoomCard(),
              const SizedBox(height: 14),
              _menuCard([
                _menuRow(
                  Icons.shopping_cart,
                  'Store',
                  Colors.deepPurpleAccent,
                  () => _showMessage('Store'),
                ),
                _menuRow(
                  Icons.groups,
                  'Join Agency',
                  brightGreen,
                  () => _showMessage('Join Agency'),
                ),
                _menuRow(
                  Icons.emoji_events,
                  'Medal',
                  gold,
                  () => _showMessage('Medal'),
                ),
                _menuRow(
                  Icons.workspace_premium,
                  'Title',
                  Colors.lightBlue,
                  () => _showMessage('Title'),
                ),
                _menuRow(
                  Icons.mail,
                  'Invitation',
                  Colors.pinkAccent,
                  () => _showMessage('Invitation'),
                ),
              ]),
              const SizedBox(height: 14),
              _menuCard([
                _menuRow(
                  Icons.headset_mic,
                  'Contact',
                  Colors.lightBlue,
                  () => _showMessage('Contact'),
                ),
                _menuRow(
                  Icons.settings,
                  'Settings',
                  brightGreen,
                  _openSettings,
                ),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _profileHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF007B43),
            Color(0xFF003D25),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: gold, width: 1.3),
        boxShadow: [
          BoxShadow(
            color: mainGreen.withOpacity(0.16),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: gold, width: 2),
            ),
            child: CircleAvatar(
              radius: 39,
              backgroundColor: gold,
              backgroundImage:
                  photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
              child: photoUrl.isEmpty
                  ? const Icon(
                      Icons.person,
                      size: 48,
                      color: darkGreen,
                    )
                  : null,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'ID: $userID',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: _copyID,
                      child: const Icon(
                        Icons.copy,
                        color: Colors.white70,
                        size: 15,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on,
                      color: Colors.white70,
                      size: 15,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        country,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Sending Level $sendingLevel',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: brightGreen,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Receiving Level $receivingLevel',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF70D68A),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                GestureDetector(
                  onTap: _editProfile,
                  child: const Text(
                    'Edit Profile  ›',
                    style: TextStyle(
                      color: gold,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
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

  Widget _statisticsCard() {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 13,
        horizontal: 3,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF064B2F),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: brightGreen,
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          _statItem(Icons.star, gold, 'Following', '0'),
          _statItem(Icons.favorite, Colors.pinkAccent, 'Followers', '0'),
          _statItem(Icons.visibility, Colors.purpleAccent, 'Visitor', '0'),
          _statItem(Icons.diamond, Colors.lightBlue, 'Earning', '0'),
          _statItem(Icons.card_giftcard, Colors.pinkAccent, 'Send gifts', '0'),
        ],
      ),
    );
  }

  Widget _statItem(
    IconData icon,
    Color color,
    String title,
    String value,
  ) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: color, size: 23),
          const SizedBox(height: 7),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 1,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _vipBanner() {
    return GestureDetector(
      onTap: () => _showMessage('VIP Center'),
      child: Container(
        height: 76,
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFF000000),
              Color(0xFF302000),
              Color(0xFF000000),
            ],
          ),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: gold, width: 1.5),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Positioned(
              left: 15,
              child: Icon(
                Icons.workspace_premium,
                color: gold,
                size: 38,
              ),
            ),
            const Text(
              'VIP',
              style: TextStyle(
                color: gold,
                fontSize: 38,
                fontWeight: FontWeight.w900,
                fontStyle: FontStyle.italic,
                letterSpacing: 4,
              ),
            ),
            const Positioned(
              right: 13,
              child: Icon(
                Icons.diamond,
                color: Colors.lightBlueAccent,
                size: 48,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _walletCard() {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFD5EBDD),
        ),
        boxShadow: [
          BoxShadow(
            color: darkGreen.withOpacity(0.07),
            blurRadius: 7,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          GestureDetector(
            onTap: _openWallet,
            child: const Row(
              children: [
                Icon(
                  Icons.account_balance_wallet,
                  color: mainGreen,
                  size: 25,
                ),
                SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'My wallet',
                    style: TextStyle(
                      color: darkGreen,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right, color: Colors.black54),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _walletBox(
                'Coin',
                _formatCoins(coinBalance),
                Icons.monetization_on,
                const Color(0xFF20D99A),
                _openWallet,
              ),
              const SizedBox(width: 9),
              _walletBox(
                'Earning',
                '0',
                Icons.account_balance_wallet,
                const Color(0xFFC77DFF),
                _openWallet,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _walletBox(
    String title,
    String amount,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 9,
            vertical: 13,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                color.withOpacity(0.28),
                color.withOpacity(0.12),
              ],
            ),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: color.withOpacity(0.55)),
          ),
          child: Row(
            children: [
              Icon(icon, color: mainGreen, size: 28),
              const SizedBox(width: 7),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: darkGreen,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      amount,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: darkGreen,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.add_circle,
                color: mainGreen,
                size: 21,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _shortcutCard() {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 15,
        horizontal: 5,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE0F0E6),
        ),
      ),
      child: Row(
        children: [
          _shortcut(
            Icons.card_giftcard,
            'Reward',
            const Color(0xFF9C50E8),
          ),
          _shortcut(
            Icons.groups,
            'My Family',
            brightGreen,
          ),
          _shortcut(
            Icons.shopping_bag,
            'Item Bag',
            Colors.blue,
          ),
          _shortcut(
            Icons.favorite,
            'CP',
            Colors.pinkAccent,
          ),
        ],
      ),
    );
  }

  Widget _shortcut(
    IconData icon,
    String title,
    Color color,
  ) {
    return Expanded(
      child: GestureDetector(
        onTap: () => _showMessage(title),
        child: Column(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: color.withOpacity(0.16),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: color.withOpacity(0.4),
                ),
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.12),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: Icon(
                icon,
                color: color,
                size: 29,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: darkGreen,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _myRoomCard() {
    return GestureDetector(
      onTap: () => _showMessage('My Room'),
      child: Container(
        height: 85,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFF008B45),
              Color(0xFF003D25),
              Color(0xFF20D99A),
            ],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: brightGreen,
            width: 1.5,
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.home,
              color: Colors.white,
              size: 32,
            ),
            const SizedBox(width: 13),
            const Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'My Room',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Welcome to your room',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward,
              color: gold,
              size: 32,
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuCard(List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE1EDE5),
        ),
        boxShadow: [
          BoxShadow(
            color: darkGreen.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _menuRow(
    IconData icon,
    String title,
    Color color,
    VoidCallback onTap,
  ) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        height: 52,
        child: Row(
          children: [
            SizedBox(
              width: 37,
              child: Icon(
                icon,
                color: color,
                size: 23,
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: Color(0xFF18251E),
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: Colors.black87,
              size: 23,
            ),
          ],
        ),
      ),
    );
  }
}
