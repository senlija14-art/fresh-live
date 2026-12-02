import 'package:flutter/material.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_text_field.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final pinController = TextEditingController();
  final confirmPinController = TextEditingController();

  static const Color darkGreen = Color(0xFF003D25);
  static const Color mainGreen = Color(0xFF008B45);
  static const Color gold = Color(0xFFFFD45C);

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    pinController.dispose();
    confirmPinController.dispose();
    super.dispose();
  }

  void register() {
    final name = nameController.text.trim();
    final phone = phoneController.text.trim();
    final pin = pinController.text.trim();
    final confirmPin = confirmPinController.text.trim();

    if (name.length < 3) {
      showMessage('কমপক্ষে ৩ অক্ষরের নাম দিন');
      return;
    }

    if (!RegExp(r'^01[3-9]\d{8}$').hasMatch(phone)) {
      showMessage('সঠিক মোবাইল নম্বর দিন');
      return;
    }

    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
      showMessage('৪ সংখ্যার PIN দিন');
      return;
    }

    if (pin != confirmPin) {
      showMessage('দুইটি PIN মিলছে না');
      return;
    }

    showMessage('অ্যাকাউন্ট তৈরির ব্যবস্থা পরের ধাপে যুক্ত হবে');
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FBF6),
      appBar: AppBar(
        title: const Text('Create Account'),
        backgroundColor: darkGreen,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            children: [
              const Icon(
                Icons.person_add_alt_1,
                size: 75,
                color: mainGreen,
              ),
              const SizedBox(height: 12),
              const Text(
                'Join Fresh Live',
                style: TextStyle(
                  color: darkGreen,
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 28),
              AppTextField(
                hintText: 'আপনার নাম',
                controller: nameController,
                prefixIcon: Icons.person,
              ),
              const SizedBox(height: 15),
              AppTextField(
                hintText: 'মোবাইল নম্বর',
                controller: phoneController,
                prefixIcon: Icons.phone,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 15),
              AppTextField(
                hintText: '৪ সংখ্যার PIN',
                controller: pinController,
                prefixIcon: Icons.lock,
                keyboardType: TextInputType.number,
                obscureText: true,
              ),
              const SizedBox(height: 15),
              AppTextField(
                hintText: 'আবার PIN লিখুন',
                controller: confirmPinController,
                prefixIcon: Icons.lock_outline,
                keyboardType: TextInputType.number,
                obscureText: true,
              ),
              const SizedBox(height: 25),
              AppButton(
                text: 'Create Account',
                icon: Icons.person_add,
                onPressed: register,
              ),
              const SizedBox(height: 16),
              const Text(
                'Fresh Live-এ আপনাকে স্বাগতম',
                style: TextStyle(
                  color: mainGreen,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
