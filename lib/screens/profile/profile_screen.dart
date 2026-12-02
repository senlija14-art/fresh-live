import 'package:flutter/material.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const Color darkGreen = Color(0xFF003D25);
  static const Color mainGreen = Color(0xFF008B45);
  static const Color gold = Color(0xFFFFD45C);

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
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Settings পরের ধাপে যুক্ত হবে'),
                ),
              );
            },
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
                  const Text(
                    'Fresh Live User',
                    style: TextStyle(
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
                      Icon(Icons.workspace_premium, color: gold, size: 18),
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
            _menuItem(Icons.edit, 'Edit Profile'),
            _menuItem(Icons.account_balance_wallet, 'My Wallet'),
            _menuItem(Icons.workspace_premium, 'VIP Center'),
            _menuItem(Icons.card_giftcard, 'My Gifts'),
            _menuItem(Icons.people, 'My Friends'),
            _menuItem(Icons.settings, 'Settings'),
            _menuItem(Icons.help_outline, 'Help & Support'),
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
          border: Border.all(color: const Color(0xFFD5EBDD)),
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

  Widget _menuItem(IconData icon, String title) {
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
        onTap: () {},
      ),
    );
  }
}
