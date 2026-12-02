
import 'package:flutter/material.dart';

class FriendsScreen extends StatelessWidget {
  const FriendsScreen({super.key});

  static const Color darkGreen = Color(0xFF003D25);
  static const Color mainGreen = Color(0xFF008B45);
  static const Color gold = Color(0xFFFFD45C);

  final List<Map<String, dynamic>> friends = const [
    {
      'name': 'Rahim',
      'id': '10000001',
      'online': true,
      'level': 5,
    },
    {
      'name': 'Karim',
      'id': '10000002',
      'online': false,
      'level': 8,
    },
    {
      'name': 'Sadia',
      'id': '10000003',
      'online': true,
      'level': 12,
    },
    {
      'name': 'Nusrat',
      'id': '10000004',
      'online': false,
      'level': 3,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FBF6),
      appBar: AppBar(
        title: const Text('My Friends'),
        backgroundColor: darkGreen,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('বন্ধু খোঁজার ব্যবস্থা পরে যুক্ত হবে'),
                ),
              );
            },
            icon: const Icon(Icons.person_add_alt_1),
          ),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: friends.length,
        itemBuilder: (context, index) {
          final friend = friends[index];

          return Card(
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              contentPadding: const EdgeInsets.all(12),
              leading: CircleAvatar(
                radius: 26,
                backgroundColor: mainGreen,
                child: Text(
                  friend['name'][0],
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                  ),
                ),
              ),
              title: Text(
                friend['name'],
                style: const TextStyle(
                  color: darkGreen,
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                'ID: ${friend['id']}  •  Level ${friend['level']}',
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.circle,
                    size: 10,
                    color: friend['online']
                        ? Colors.green
                        : Colors.grey,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    friend['online'] ? 'Online' : 'Offline',
                    style: const TextStyle(fontSize: 11),
                  ),
                ],
              ),
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      '${friend['name']} এর প্রোফাইল পরে যুক্ত হবে',
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
