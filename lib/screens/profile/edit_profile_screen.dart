
import 'package:flutter/material.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() =>
      _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  static const Color darkGreen = Color(0xFF003D25);
  static const Color mainGreen = Color(0xFF008B45);

  final nameController =
      TextEditingController(text: 'Fresh Live User');

  final bioController =
      TextEditingController(text: 'Welcome to Fresh Live');

  String selectedCountry = 'Bangladesh';

  @override
  void dispose() {
    nameController.dispose();
    bioController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FBF6),
      appBar: AppBar(
        title: const Text('Edit Profile'),
        backgroundColor: darkGreen,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const CircleAvatar(
              radius: 55,
              backgroundColor: mainGreen,
              child: Icon(
                Icons.person,
                size: 65,
                color: Colors.white,
              ),
            ),
            TextButton(
              onPressed: () {
                _showMessage('ছবি পরিবর্তনের ব্যবস্থা পরে যুক্ত হবে');
              },
              child: const Text(
                'Change Profile Photo',
                style: TextStyle(color: mainGreen),
              ),
            ),
            const SizedBox(height: 20),
            _field(
              label: 'Your Name',
              controller: nameController,
              icon: Icons.person,
            ),
            const SizedBox(height: 16),
            _field(
              label: 'About Me',
              controller: bioController,
              icon: Icons.info,
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: selectedCountry,
              decoration: const InputDecoration(
                labelText: 'Country',
                prefixIcon: Icon(Icons.flag),
                filled: true,
              ),
              items: const [
                'Bangladesh',
                'India',
                'Pakistan',
                'Philippines',
                'Others',
              ].map((country) {
                return DropdownMenuItem(
                  value: country,
                  child: Text(country),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    selectedCountry = value;
                  });
                }
              },
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: mainGreen,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  if (nameController.text.trim().length < 3) {
                    _showMessage('কমপক্ষে ৩ অক্ষরের নাম দিন');
                    return;
                  }

                  _showMessage('প্রোফাইল সেভ করার ব্যবস্থা পরে যুক্ত হবে');
                },
                child: const Text(
                  'Save Changes',
                  style: TextStyle(fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: mainGreen),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}
