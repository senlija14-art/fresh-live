
import 'package:flutter/material.dart';

class VipScreen extends StatelessWidget {
  const VipScreen({super.key});

  static const Color darkGreen = Color(0xFF003D25);
  static const Color mainGreen = Color(0xFF008B45);
  static const Color gold = Color(0xFFFFD45C);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FBF6),
      appBar: AppBar(
        title: const Text('VIP Center'),
        backgroundColor: darkGreen,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [darkGreen, mainGreen],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: gold),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.workspace_premium,
                    color: gold,
                    size: 65,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'FRESH LIVE VIP',
                    style: TextStyle(
                      color: gold,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Unlock special VIP benefits',
                    style: TextStyle(color: Colors.white),
                  ),
                  SizedBox(height: 14),
                  Text(
                    'Your Current Level: VIP 0',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'VIP Levels',
                style: TextStyle(
                  color: darkGreen,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 12),
            ...List.generate(7, (index) {
              final level = index + 1;

              return Card(
                color: Colors.white,
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: gold,
                    child: Text(
                      'V$level',
                      style: const TextStyle(
                        color: darkGreen,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    'VIP Level $level',
                    style: const TextStyle(
                      color: darkGreen,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(
                    'Special VIP Frame • Badge • Benefits',
                  ),
                  trailing: const Icon(
                    Icons.lock_outline,
                    color: mainGreen,
                  ),
                ),
              );
            }),
            const SizedBox(height: 12),
            const Text(
              'VIP benefits and level requirements will be connected later.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}
