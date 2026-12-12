
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const Color darkGreen = Color(0xFF003D25);
  static const Color mainGreen = Color(0xFF008B45);

  bool notificationsEnabled = true;
  bool soundEnabled = true;
  bool vibrationEnabled = true;
  bool loggingOut = false;

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Logout'),
          content: const Text(
            'আপনি কি নিশ্চিতভাবে লগ আউট করতে চান?',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('না'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: const Text('হ্যাঁ, লগ আউট'),
            ),
          ],
        );
      },
    );

    if (confirm != true || !mounted) return;

    setState(() {
      loggingOut = true;
    });

    try {
      await Supabase.instance.client.auth.signOut();

      // main.dart-এর AuthGate নিজে থেকেই
      // লগইন স্ক্রিন দেখাবে।
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loggingOut = false;
      });

      _showMessage('লগ আউট করা যায়নি: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FBF6),
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: darkGreen,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _sectionTitle('General'),

          _settingTile(
            icon: Icons.language,
            title: 'Language',
            subtitle: 'English',
            onTap: () =>
                _showMessage('ভাষা পরিবর্তন পরে যুক্ত হবে'),
          ),

          _settingTile(
            icon: Icons.notifications,
            title: 'Notifications',
            subtitle: 'Manage notifications',
            trailing: Switch(
              value: notificationsEnabled,
              activeThumbColor: mainGreen,
              onChanged: (value) {
                setState(() {
                  notificationsEnabled = value;
                });
              },
            ),
          ),

          _settingTile(
            icon: Icons.volume_up,
            title: 'Sound',
            subtitle: 'App sound',
            trailing: Switch(
              value: soundEnabled,
              activeThumbColor: mainGreen,
              onChanged: (value) {
                setState(() {
                  soundEnabled = value;
                });
              },
            ),
          ),

          _settingTile(
            icon: Icons.vibration,
            title: 'Vibration',
            subtitle: 'Vibration alerts',
            trailing: Switch(
              value: vibrationEnabled,
              activeThumbColor: mainGreen,
              onChanged: (value) {
                setState(() {
                  vibrationEnabled = value;
                });
              },
            ),
          ),

          _sectionTitle('Privacy & Security'),

          _settingTile(
            icon: Icons.lock,
            title: 'Change PIN',
            onTap: () =>
                _showMessage('PIN পরিবর্তন পরে যুক্ত হবে'),
          ),

          _settingTile(
            icon: Icons.privacy_tip,
            title: 'Privacy Policy',
            onTap: () =>
                _showMessage('Privacy Policy পরে যুক্ত হবে'),
          ),

          _settingTile(
            icon: Icons.block,
            title: 'Blocked Users',
            onTap: () =>
                _showMessage('Blocked Users পরে যুক্ত হবে'),
          ),

          _sectionTitle('Support'),

          _settingTile(
            icon: Icons.help,
            title: 'Help & Support',
            onTap: () =>
                _showMessage('Support পরে যুক্ত হবে'),
          ),

          _settingTile(
            icon: Icons.info,
            title: 'About Fresh Live',
            onTap: () =>
                _showMessage('Fresh Live Version 1.0.0'),
          ),

          const SizedBox(height: 15),

          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.all(14),
            ),
            onPressed: loggingOut ? null : _logout,
            icon: loggingOut
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.logout),
            label: Text(
              loggingOut ? 'Logging out...' : 'Logout',
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(
        top: 18,
        bottom: 8,
        left: 8,
      ),
      child: Text(
        title,
        style: const TextStyle(
          color: mainGreen,
          fontSize: 17,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _settingTile({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return Card(
      color: Colors.white,
      child: ListTile(
        leading: Icon(icon, color: mainGreen),
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle),
        trailing: trailing ?? const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
