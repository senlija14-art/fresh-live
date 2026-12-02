import 'package:flutter/material.dart';
import '../../widgets/common/app_button.dart';
import '../../widgets/common/app_text_field.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController phoneController =
      TextEditingController();

  final TextEditingController pinController =
      TextEditingController();

  bool isLoading = false;

  static const Color darkGreen = Color(0xFF003D25);
  static const Color mainGreen = Color(0xFF008B45);
  static const Color gold = Color(0xFFFFD45C);

  @override
  void dispose() {
    phoneController.dispose();
    pinController.dispose();
    super.dispose();
  }

  void login() {
    final phone = phoneController.text.trim();
    final pin = pinController.text.trim();

    if (!RegExp(r'^01[3-9]\d{8}$').hasMatch(phone)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('সঠিক মোবাইল নম্বর দিন'),
        ),
      );
      return;
    }

    if (!RegExp(r'^\d{4}$').hasMatch(pin)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('৪ সংখ্যার PIN দিন'),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('লগইন সিস্টেম পরের ধাপে যুক্ত হবে'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4FBF6),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Container(
                  width: 100,
                  height: 100,
                  decoration: const BoxDecoration(
                    color: darkGreen,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.mic,
                    color: gold,
                    size: 55,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Fresh Live',
                  style: TextStyle(
                    color: darkGreen,
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Connect, Talk & Make Friends',
                  style: TextStyle(
                    color: Colors.black54,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 35),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Welcome Back!',
                    style: TextStyle(
                      color: darkGreen,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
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
                const SizedBox(height: 25),
                AppButton(
                  text: 'Login',
                  onPressed: login,
                  icon: Icons.login,
                ),
                const SizedBox(height: 20),
                const Text(
                  'নতুন ব্যবহারকারী? Registration পরের ধাপে যুক্ত হবে।',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: mainGreen,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
