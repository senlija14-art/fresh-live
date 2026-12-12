
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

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

  File? backgroundImage;
  bool isLoading = false;
  bool isPickingImage = false;

  static const Color darkGreen = Color(0xFF003D25);
  static const Color mainGreen = Color(0xFF008B45);
  static const Color gold = Color(0xFFFFD45C);

  @override
  void initState() {
    super.initState();
    loadBackgroundImage();
  }

  Future<String> getBackgroundPath() async {
    final directory = await getApplicationDocumentsDirectory();
    return '${directory.path}/fresh_live_login_background.jpg';
  }

  Future<void> loadBackgroundImage() async {
    try {
      final path = await getBackgroundPath();
      final file = File(path);

      if (await file.exists() && mounted) {
        setState(() {
          backgroundImage = file;
        });
      }
    } catch (_) {}
  }

  Future<void> changeBackgroundImage() async {
    if (isPickingImage) return;

    setState(() {
      isPickingImage = true;
    });

    try {
      final picker = ImagePicker();

      final XFile? pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );

      if (pickedFile == null) return;

      final path = await getBackgroundPath();
      final savedFile = await File(pickedFile.path).copy(path);

      if (!mounted) return;

      setState(() {
        backgroundImage = savedFile;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('লগইন ব্যাকগ্রাউন্ড ছবি সেভ হয়েছে'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('ছবি সেভ করা যায়নি: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isPickingImage = false;
        });
      }
    }
  }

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
      backgroundColor: darkGreen,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (backgroundImage != null)
            Image.file(
              backgroundImage!,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(color: darkGreen);
              },
            )
          else
            Container(color: darkGreen),

          Container(
            color: Colors.black.withOpacity(0.58),
          ),

          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.topRight,
                    child: OutlinedButton.icon(
                      onPressed: isPickingImage
                          ? null
                          : changeBackgroundImage,
                      icon: isPickingImage
                          ? const SizedBox(
                              width: 17,
                              height: 17,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: gold,
                              ),
                            )
                          : const Icon(
                              Icons.image,
                              color: gold,
                            ),
                      label: const Text(
                        'ছবি পরিবর্তন',
                        style: TextStyle(color: Colors.white),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: gold),
                      ),
                    ),
                  ),

                  const SizedBox(height: 35),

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
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Connect, Talk & Make Friends',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                    ),
                  ),

                  const SizedBox(height: 40),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.92),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      children: [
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
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
