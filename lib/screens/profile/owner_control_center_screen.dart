
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class OwnerControlCenterScreen extends StatefulWidget {
  const OwnerControlCenterScreen({super.key});

  @override
  State<OwnerControlCenterScreen> createState() =>
      _OwnerControlCenterScreenState();
}

class _OwnerControlCenterScreenState
    extends State<OwnerControlCenterScreen> {
  static const Color bg = Color(0xFF180027);
  static const Color panel = Color(0xFF34204C);
  static const Color gold = Color(0xFFFFD45C);

  static const String appAssetsBucket = 'app-assets';
  static const String bannerSettingKey = 'banner_photo_urls';
  static const String appLogoSettingKey = 'app_logo_url';

  final SupabaseClient db = Supabase.instance.client;
  final ImagePicker picker = ImagePicker();

  bool loading = true;
  bool saving = false;
  String? error;

  List<Map<String, dynamic>> frames = [];
  Map<String, dynamic> settings = {};
  List<String> bannerUrls = [];

  final Map<String, String> controlGroups = {
    'User Management': 'user_management',
    'Live Room Control': 'live_room_control',
    'Coins & Wallet': 'coins_wallet',
    'VIP & SVIP': 'vip_svip',
    'Gifts & Rewards': 'gifts_rewards',
    'Games': 'games',
    'Messages & Chat': 'messages_chat',
    'Banner & Notices': 'banner_notices',
    'Security & Moderation': 'security_moderation',
  };

  final Map<String, IconData> controlIcons = {
    'User Management': Icons.people_alt,
    'Live Room Control': Icons.mic,
    'Coins & Wallet': Icons.account_balance_wallet,
    'VIP & SVIP': Icons.workspace_premium,
    'Gifts & Rewards': Icons.card_giftcard,
    'Games': Icons.sports_esports,
    'Messages & Chat': Icons.chat,
    'Banner & Notices': Icons.campaign,
    'Security & Moderation': Icons.shield,
    'Maintenance Mode': Icons.build_circle,
    'Global Announcements': Icons.notifications_active,
  };

  @override
  void initState() {
    super.initState();
    loadAll();
  }

  Future<bool> verifyOwner() async {
    final result = await db.rpc('is_app_owner');
    return result == true;
  }

  List<String> parseBannerUrls(dynamic value) {
    if (value is List) {
      return value
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList();
    }

    if (value is String && value.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(value);

        if (decoded is List) {
          return decoded
              .map((item) => item.toString().trim())
              .where((item) => item.isNotEmpty)
              .toList();
        }

        return [value.trim()];
      } catch (_) {
        return [value.trim()];
      }
    }

    return [];
  }

  Future<void> loadAll() async {
    if (!mounted) return;

    setState(() {
      loading = true;
      error = null;
    });

    try {
      if (!await verifyOwner()) {
        throw Exception('Owner access denied.');
      }

      final frameRows = await db
          .from('profile_frames')
          .select()
          .order('created_at', ascending: false);

      final settingRows =
          await db.from('app_control_settings').select();

      final loaded = <String, dynamic>{};

      for (final row in settingRows) {
        loaded[row['setting_key'].toString()] =
            row['setting_value'];
      }

      final loadedBanners =
          parseBannerUrls(loaded[bannerSettingKey]);

      if (loadedBanners.isEmpty) {
        final oldBanner = loaded['banner_photo_url'];

        if (oldBanner is String && oldBanner.trim().isNotEmpty) {
          loadedBanners.add(oldBanner.trim());
        }
      }

      if (!mounted) return;

      setState(() {
        frames = List<Map<String, dynamic>>.from(frameRows);
        settings = loaded;
        bannerUrls = loadedBanners;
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

  void notify(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> saveSetting(
    String key,
    dynamic value,
  ) async {
    if (saving) return;

    setState(() => saving = true);

    try {
      if (!await verifyOwner()) {
        throw Exception('Owner access denied.');
      }

      final user = db.auth.currentUser;

      if (user == null) {
        throw Exception('Please sign in again.');
      }

      await db.from('app_control_settings').upsert({
        'setting_key': key,
        'setting_value': value,
        'updated_by': user.id,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });

      if (mounted) {
        setState(() => settings[key] = value);
      }

      notify('Setting saved.');
    } catch (e) {
      notify('Could not save setting: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  String settingPhotoUrl(String key) {
    final value = settings[key];

    if (value is String) return value.trim();

    if (value is Map) {
      return (value['url'] ?? '').toString().trim();
    }

    return '';
  }

  Future<String> uploadImageFile({
    required XFile picked,
    required String folder,
  }) async {
    final user = db.auth.currentUser;

    if (user == null) {
      throw Exception('Please sign in again.');
    }

    final extension = picked.name.contains('.')
        ? picked.name.split('.').last.toLowerCase()
        : 'jpg';

    final safeExtension =
        RegExp(r'^[a-z0-9]+$').hasMatch(extension)
            ? extension
            : 'jpg';

    final path =
        '$folder/${user.id}/${DateTime.now().microsecondsSinceEpoch}.$safeExtension';

    await db.storage.from(appAssetsBucket).upload(
      path,
      File(picked.path),
      fileOptions: const FileOptions(upsert: false),
    );

    return db.storage.from(appAssetsBucket).getPublicUrl(path);
  }

  Future<void> uploadAppLogo() async {
    if (saving) return;

    try {
      if (!await verifyOwner()) {
        throw Exception('Owner access denied.');
      }

      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 95,
      );

      if (picked == null) return;

      setState(() => saving = true);

      final url = await uploadImageFile(
        picked: picked,
        folder: 'app-logo',
      );

      final user = db.auth.currentUser;

      if (user == null) {
        throw Exception('Please sign in again.');
      }

      await db.from('app_control_settings').upsert({
        'setting_key': appLogoSettingKey,
        'setting_value': url,
        'updated_by': user.id,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });

      if (!mounted) return;

      setState(() {
        settings[appLogoSettingKey] = url;
      });

      notify('App logo updated successfully.');
    } catch (e) {
      notify('App logo upload failed: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> uploadLoginPhoto() async {
    if (saving) return;

    try {
      if (!await verifyOwner()) {
        throw Exception('Owner access denied.');
      }

      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );

      if (picked == null) return;

      setState(() => saving = true);

      final url = await uploadImageFile(
        picked: picked,
        folder: 'login-photo',
      );

      final user = db.auth.currentUser!;

      await db.from('app_control_settings').upsert({
        'setting_key': 'login_photo_url',
        'setting_value': url,
        'updated_by': user.id,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });

      if (!mounted) return;

      setState(() {
        settings['login_photo_url'] = url;
      });

      notify('Login photo uploaded.');
    } catch (e) {
      notify('Upload failed: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> uploadBannerPhoto() async {
    if (saving) return;

    try {
      if (!await verifyOwner()) {
        throw Exception('Owner access denied.');
      }

      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );

      if (picked == null) return;

      setState(() => saving = true);

      final url = await uploadImageFile(
        picked: picked,
        folder: 'banner-photo',
      );

      final updatedUrls = [...bannerUrls, url];
      final user = db.auth.currentUser!;

      await db.from('app_control_settings').upsert({
        'setting_key': bannerSettingKey,
        'setting_value': updatedUrls,
        'updated_by': user.id,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });

      if (!mounted) return;

      setState(() {
        bannerUrls = updatedUrls;
        settings[bannerSettingKey] = updatedUrls;
      });

      notify('Banner added successfully.');
    } catch (e) {
      notify('Banner upload failed: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> deleteBanner(int index) async {
    if (saving || index < 0 || index >= bannerUrls.length) return;

    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: panel,
        title: const Text(
          'Delete banner?',
          style: TextStyle(color: gold),
        ),
        content: const Text(
          'এই ব্যানারটি তালিকা থেকে সরাতে চান?',
          style: TextStyle(color: Colors.white),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (yes != true) return;

    setState(() => saving = true);

    try {
      if (!await verifyOwner()) {
        throw Exception('Owner access denied.');
      }

      final updatedUrls = [...bannerUrls]..removeAt(index);
      final user = db.auth.currentUser!;

      await db.from('app_control_settings').upsert({
        'setting_key': bannerSettingKey,
        'setting_value': updatedUrls,
        'updated_by': user.id,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });

      if (!mounted) return;

      setState(() {
        bannerUrls = updatedUrls;
        settings[bannerSettingKey] = updatedUrls;
      });

      notify('Banner deleted.');
    } catch (e) {
      notify('Delete failed: $e');
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Widget appPhotoTile({
    required String title,
    required String settingKey,
    required IconData icon,
    required VoidCallback onUpload,
  }) {
    final url = settingPhotoUrl(settingKey);

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          Icon(icon, color: gold, size: 25),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (url.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                url,
                width: 55,
                height: 45,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) {
                  return const Icon(
                    Icons.broken_image,
                    color: gold,
                  );
                },
              ),
            ),
          const SizedBox(width: 7),
          IconButton(
            onPressed: saving ? null : onUpload,
            icon: Icon(
              url.isEmpty ? Icons.add_photo_alternate : Icons.edit,
              color: gold,
            ),
            tooltip: 'Upload or change',
          ),
        ],
      ),
    );
  }

  Widget bannerSection() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: panel,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white12),
          ),
          child: Row(
            children: [
              const Icon(Icons.panorama, color: gold, size: 25),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Home Banners',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              Text(
                '${bannerUrls.length}',
                style: const TextStyle(
                  color: gold,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 7),
              IconButton(
                onPressed: saving ? null : uploadBannerPhoto,
                icon: const Icon(
                  Icons.add_photo_alternate,
                  color: gold,
                ),
                tooltip: 'Add banner',
              ),
            ],
          ),
        ),
        const SizedBox(height: 9),
        if (bannerUrls.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: panel,
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.collections_outlined,
                  color: Colors.white38,
                  size: 34,
                ),
                SizedBox(height: 6),
                Text(
                  'No banners uploaded',
                  style: TextStyle(color: Colors.white54),
                ),
              ],
            ),
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: bannerUrls.length,
            gridDelegate:
                const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 9,
              mainAxisSpacing: 9,
              childAspectRatio: 1.45,
            ),
            itemBuilder: (context, index) {
              return Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      bannerUrls[index],
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) {
                        return Container(
                          color: panel,
                          child: const Icon(
                            Icons.broken_image,
                            color: gold,
                          ),
                        );
                      },
                    ),
                  ),
                  Positioned(
                    left: 6,
                    top: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black87,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(
                          color: gold,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 4,
                    top: 4,
                    child: Material(
                      color: const Color(0xBF000000),
                      shape: const CircleBorder(),
                      child: IconButton(
                        constraints: const BoxConstraints(
                          minWidth: 34,
                          minHeight: 34,
                        ),
                        padding: EdgeInsets.zero,
                        onPressed: saving
                            ? null
                            : () => deleteBanner(index),
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.redAccent,
                          size: 19,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
      ],
    );
  }

  Future<void> editFrame([
    Map<String, dynamic>? frame,
  ]) async {
    final controller = TextEditingController(
      text: frame?['name']?.toString() ?? '',
    );

    final formKey = GlobalKey<FormState>();

    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: panel,
        title: Text(
          frame == null ? 'Add Profile Frame' : 'Edit Profile Frame',
          style: const TextStyle(color: gold),
        ),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'Frame name',
              labelStyle: TextStyle(color: Colors.white70),
            ),
            validator: (v) {
              if (v == null || v.trim().isEmpty) {
                return 'Enter a frame name.';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, controller.text.trim());
              }
            },
            child: const Text('Continue'),
          ),
        ],
      ),
    );

    controller.dispose();

    if (name == null) return;

    if (frame != null) {
      await updateFrameName(frame, name);
      return;
    }

    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 90,
    );

    if (picked == null) return;

    await uploadFrame(name, picked);
  }

  Future<void> uploadFrame(
    String name,
    XFile picked,
  ) async {
    if (saving) return;

    setState(() => saving = true);

    try {
      if (!await verifyOwner()) {
        throw Exception('Owner access denied.');
      }

      final user = db.auth.currentUser!;

      final extension = picked.name.contains('.')
          ? picked.name.split('.').last
          : 'png';

      final path =
          '${user.id}/${DateTime.now().microsecondsSinceEpoch}.$extension';

      await db.storage.from('profile-frames').upload(
        path,
        File(picked.path),
        fileOptions: const FileOptions(upsert: false),
      );

      final url = db.storage
          .from('profile-frames')
          .getPublicUrl(path);

      await db.from('profile_frames').insert({
        'name': name,
        'image_url': url,
        'storage_path': path,
        'is_active': true,
      });

      await loadAll();
      notify('Profile frame added.');
    } catch (e) {
      notify('Upload failed: $e');
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> updateFrameName(
    Map<String, dynamic> frame,
    String name,
  ) async {
    try {
      if (!await verifyOwner()) {
        throw Exception('Owner access denied.');
      }

      await db.from('profile_frames').update({
        'name': name,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', frame['id']);

      await loadAll();
      notify('Frame updated.');
    } catch (e) {
      notify('Update failed: $e');
    }
  }

  Future<void> toggleFrame(
    Map<String, dynamic> frame,
    bool active,
  ) async {
    try {
      if (!await verifyOwner()) {
        throw Exception('Owner access denied.');
      }

      await db.from('profile_frames').update({
        'is_active': active,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', frame['id']);

      await loadAll();

      notify(active ? 'Frame activated.' : 'Frame deactivated.');
    } catch (e) {
      notify('Could not update frame: $e');
    }
  }

  Future<void> deleteFrame(
    Map<String, dynamic> frame,
  ) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: panel,
        title: const Text(
          'Delete frame?',
          style: TextStyle(color: gold),
        ),
        content: Text(
          'Delete ${frame['name']} permanently?',
          style: const TextStyle(color: Colors.white),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (yes != true) return;

    try {
      if (!await verifyOwner()) {
        throw Exception('Owner access denied.');
      }

      await db
          .from('profile_frames')
          .delete()
          .eq('id', frame['id']);

      final path = frame['storage_path']?.toString() ?? '';

      if (path.isNotEmpty) {
        await db.storage.from('profile-frames').remove([path]);
      }

      await loadAll();
      notify('Frame deleted.');
    } catch (e) {
      notify('Delete failed: $e');
    }
  }

  Widget sectionTitle(
    String title,
    IconData icon,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 17, 2, 9),
      child: Row(
        children: [
          Icon(icon, color: gold, size: 20),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              color: gold,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget settingTile(
    String title,
    String key,
  ) {
    final current = settings[key];

    final enabled = current is Map
        ? current['enabled'] == true
        : current == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(12),
      ),
      child: SwitchListTile(
        dense: true,
        activeColor: gold,
        secondary: Icon(
          controlIcons[title] ?? Icons.settings,
          color: gold,
          size: 22,
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
        value: enabled,
        onChanged: saving
            ? null
            : (value) {
                saveSetting(key, {'enabled': value});
              },
      ),
    );
  }

  Widget frameTile(Map<String, dynamic> frame) {
    final active = frame['is_active'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: Image.network(
              frame['image_url'].toString(),
              width: 50,
              height: 50,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) {
                return const SizedBox(
                  width: 50,
                  height: 50,
                  child: Icon(Icons.image_not_supported, color: gold),
                );
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              frame['name'].toString(),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
          ),
          Icon(
            active ? Icons.visibility : Icons.visibility_off,
            color: active ? Colors.greenAccent : Colors.white54,
            size: 18,
          ),
          PopupMenuButton<String>(
            iconColor: gold,
            color: panel,
            onSelected: (value) {
              if (value == 'edit') editFrame(frame);
              if (value == 'toggle') {
                toggleFrame(frame, !active);
              }
              if (value == 'delete') deleteFrame(frame);
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'edit',
                child: Text('Edit name'),
              ),
              PopupMenuItem(
                value: 'toggle',
                child: Text(active ? 'Deactivate' : 'Activate'),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Text('Delete'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: const Color(0xFF31004F),
        foregroundColor: gold,
        title: const Text(
          'Owner Control Center',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: loadAll,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: loading
          ? const Center(
              child: CircularProgressIndicator(color: gold),
            )
          : error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.lock_outline,
                          color: gold,
                          size: 38,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white),
                        ),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: loadAll,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  color: gold,
                  onRefresh: loadAll,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(13, 9, 13, 28),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(15),
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFF7133A0),
                              Color(0xFF31004F),
                            ],
                          ),
                          border: Border.all(color: gold),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.admin_panel_settings,
                              color: gold,
                              size: 31,
                            ),
                            SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Apps Owner',
                                    style: TextStyle(
                                      color: gold,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    'Verified Owner • ID 0',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.verified,
                              color: Colors.greenAccent,
                            ),
                          ],
                        ),
                      ),
                      sectionTitle(
                        'App Branding',
                        Icons.branding_watermark,
                      ),
                      appPhotoTile(
                        title: 'App Logo',
                        settingKey: appLogoSettingKey,
                        icon: Icons.apps,
                        onUpload: uploadAppLogo,
                      ),
                      sectionTitle(
                        'Photos & Banners',
                        Icons.photo_library,
                      ),
                      appPhotoTile(
                        title: 'Login Photo',
                        settingKey: 'login_photo_url',
                        icon: Icons.login,
                        onUpload: uploadLoginPhoto,
                      ),
                      bannerSection(),
                      sectionTitle(
                        'Profile Frames',
                        Icons.auto_awesome,
                      ),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: saving ? null : () => editFrame(),
                          icon: const Icon(Icons.add_photo_alternate),
                          label: const Text('Add Profile Frame'),
                        ),
                      ),
                      const SizedBox(height: 9),
                      if (frames.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(14),
                          child: Center(
                            child: Text(
                              'No profile frames',
                              style: TextStyle(color: Colors.white54),
                            ),
                          ),
                        )
                      else
                        ...frames.map(frameTile),
                      sectionTitle(
                        'App Controls',
                        Icons.tune,
                      ),
                      ...controlGroups.entries.map(
                        (entry) => settingTile(
                          entry.key,
                          entry.value,
                        ),
                      ),
                      settingTile(
                        'Maintenance Mode',
                        'maintenance_mode',
                      ),
                      settingTile(
                        'Global Announcements',
                        'global_announcements',
                      ),
                    ],
                  ),
                ),
    );
  }
}
