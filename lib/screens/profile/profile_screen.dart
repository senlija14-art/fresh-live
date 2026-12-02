
import 'package:flutter/material.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const Color darkGreen = Color(0xFF003D25);
  static const Color mainGreen = Color(0xFF008B45);
  static const Color gold = Color(0xFFFFD45C);

  String name = 'Fresh Live User';
  String bio = 'Welcome to Fresh Live';
  String country = 'Bangladesh';
  String gender = 'Male';
  String birthDate = 'Not selected';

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
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profile updated successfully'),
        ),
      );
    }
  }

  void _showMessage(String title) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$title পরের ধাপে যুক্ত হবে')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FBF6),
      appBar: AppBar(
        title: const Text('My Profile'),
        backgroundColor: darkGreen,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: () => _showMessage('Settings'),
            icon: const Icon(Icons.settings),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [mainGreen, darkGreen],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: gold),
              ),
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 48,
                    backgroundColor: gold,
                    child: Icon(
                      Icons.person,
                      size: 55,
                      color: darkGreen,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'ID: 10000001',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '$country • $gender',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    bio,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 14),
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.star, color: gold, size: 18),
                      SizedBox(width: 5),
                      Text(
                        'Level 1',
                        style: TextStyle(color: gold),
                      ),
                      SizedBox(width: 18),
                      Icon(
                        Icons.workspace_premium,
                        color: gold,
                        size: 18,
                      ),
                      SizedBox(width: 5),
                      Text(
                        'VIP Normal',
                        style: TextStyle(color: gold),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            Row(
              children: [
                _infoCard('Coins', '0', Icons.monetization_on),
                const SizedBox(width: 10),
                _infoCard('Following', '0', Icons.favorite),
                const SizedBox(width: 10),
                _infoCard('Followers', '0', Icons.people),
              ],
            ),

            const SizedBox(height: 20),

            _menuItem(
              Icons.edit,
              'Edit Profile',
              _editProfile,
            ),
            _menuItem(
              Icons.account_balance_wallet,
              'My Wallet',
              () => _showMessage('My Wallet'),
            ),
            _menuItem(
              Icons.workspace_premium,
              'VIP Center',
              () => _showMessage('VIP Center'),
            ),
            _menuItem(
              Icons.card_giftcard,
              'My Gifts',
              () => _showMessage('My Gifts'),
            ),
            _menuItem(
              Icons.people,
              'My Friends',
              () => _showMessage('My Friends'),
            ),
            _menuItem(
              Icons.settings,
              'Settings',
              () => _showMessage('Settings'),
            ),
            _menuItem(
              Icons.help_outline,
              'Help & Support',
              () => _showMessage('Help & Support'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoCard(String title, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: const Color(0xFFD5EBDD),
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: mainGreen, size: 23),
            const SizedBox(height: 7),
            Text(
              value,
              style: const TextStyle(
                color: darkGreen,
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
            Text(
              title,
              style: const TextStyle(
                color: Colors.black54,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuItem(
    IconData icon,
    String title,
    VoidCallback onTap,
  ) {
    return Card(
      color: Colors.white,
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 9),
      child: ListTile(
        leading: Icon(icon, color: mainGreen),
        title: Text(
          title,
          style: const TextStyle(
            color: darkGreen,
            fontWeight: FontWeight.w600,
          ),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 15,
          color: Colors.black45,
        ),
        onTap: onTap,
      ),
    );
  }
}
