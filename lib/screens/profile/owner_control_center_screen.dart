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

  final SupabaseClient db = Supabase.instance.client;
  final ImagePicker picker = ImagePicker();

  bool loading = true;
  bool saving = false;
  String? error;

  List<Map<String, dynamic>> frames = [];
  Map<String, dynamic> settings = {};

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

  @override
  void initState() {
    super.initState();
    loadAll();
  }

  Future<bool> verifyOwner() async {
    final result = await db.rpc('is_app_owner');
    return result == true;
  }

  Future<void> loadAll() async {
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

      if (!mounted) return;

      setState(() {
        frames = List<Map<String, dynamic>>.from(frameRows);
        settings = loaded;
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

      await db.from('app_control_settings').upsert({
        'setting_key': key,
        'setting_value': value,
        'updated_by': db.auth.currentUser!.id,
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
          frame == null
              ? 'Add Profile Frame'
              : 'Edit Profile Frame',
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

      if (mounted) {
        setState(() => saving = false);
      }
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

      notify(
        active
            ? 'Frame activated for users.'
            : 'Frame deactivated.',
      );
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
        await db.storage
            .from('profile-frames')
            .remove([path]);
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
      padding: const EdgeInsets.fromLTRB(2, 18, 2, 9),
      child: Row(
        children: [
          Icon(icon, color: gold, size: 20),
          const SizedBox(width: 8),
          Text(
            title,
            style: const TextStyle(
              color: gold,
              fontSize: 16,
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
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(13),
      ),
      child: SwitchListTile(
        activeColor: gold,
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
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
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.network(
              frame['image_url'].toString(),
              width: 55,
              height: 55,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) {
                return const SizedBox(
                  width: 55,
                  height: 55,
                  child: Icon(
                    Icons.image_not_supported,
                    color: gold,
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  frame['name'].toString(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  active
                      ? 'Visible in all users’ Item Bags'
                      : 'Hidden from users',
                  style: TextStyle(
                    color: active
                        ? Colors.greenAccent
                        : Colors.white54,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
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
                child: Text(
                  active ? 'Deactivate' : 'Activate',
                ),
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
        title: const Text('Owner Control Center'),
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
                        Text(
                          error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white),
                        ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: loadAll,
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                )
              : RefreshIndicator(
                  color: gold,
                  onRefresh: loadAll,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      14, 8, 14, 28,
                    ),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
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
                              size: 34,
                            ),
                            SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Apps Owner',
                                    style: TextStyle(
                                      color: gold,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 17,
                                    ),
                                  ),
                                  Text(
                                    'Verified owner access • Public ID 0',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      sectionTitle(
                        'Profile Frames',
                        Icons.auto_awesome,
                      ),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: saving ? null : () => editFrame(),
                          icon: const Icon(
                            Icons.add_photo_alternate,
                          ),
                          label: const Text('Upload New Frame'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (frames.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(16),
                          child: Text(
                            'No profile frames added yet.',
                            style: TextStyle(color: Colors.white60),
                          ),
                        )
                      else
                        ...frames.map(frameTile),
                      sectionTitle(
                        'App-Wide Feature Controls',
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
                      const SizedBox(height: 8),
                      const Text(
                        'Feature switches save settings in Supabase. '
                        'Each app feature must read its setting to '
                        'enforce the selected state.',
                        style: TextStyle(
                          color: Colors.white54,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}
