
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/home/home_screen.dart';
import 'screens/home/home_banner_widget.dart';

const String supabaseUrl =
    'https://udiovoxipdrdfwddtarc.supabase.co';

const String supabaseAnonKey =
    'sb_publishable_-lhoEI92g6TiwXLQH2yhtA_hlgcPJa5';

const String ownerEmail = 'taigarbd1990@gmail.com';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );

  runApp(const FreshLiveApp());
}

class FreshLiveApp extends StatelessWidget {
  const FreshLiveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fresh Live',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: const Color(0xFF20D99A),
        scaffoldBackgroundColor: const Color(0xFF001B12),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF20D99A),
          brightness: Brightness.dark,
        ),
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final user = Supabase.instance.client.auth.currentUser;

        if (user == null) {
          return const GoogleLoginScreen();
        }

        final isOwner =
            (user.email ?? '').toLowerCase() == ownerEmail.toLowerCase();

        if (isOwner) {
          return const OwnerHomeScreen();
        }

        return const HomeScreen();
      },
    );
  }
}

class OwnerHomeScreen extends StatelessWidget {
  const OwnerHomeScreen({super.key});

  Future<void> _changeLoginBackground(BuildContext context) async {
    try {
      final picker = ImagePicker();

      final XFile? pickedImage = await picker.pickImage(
        source: ImageSource.gallery,
      );

      if (pickedImage == null) return;

      final Uint8List bytes = await pickedImage.readAsBytes();
      final supabase = Supabase.instance.client;

      final fileName =
          'login_${DateTime.now().millisecondsSinceEpoch}.jpg';

      await supabase.storage.from('login-background').uploadBinary(
            fileName,
            bytes,
            fileOptions: const FileOptions(
              contentType: 'image/jpeg',
              upsert: false,
            ),
          );

      final imageUrl =
          supabase.storage.from('login-background').getPublicUrl(fileName);

      await supabase.from('app_settings').upsert({
        'key': 'login_background_url',
        'value': imageUrl,
        'updated_at': DateTime.now().toIso8601String(),
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('লগইন ব্যাকগ্রাউন্ড ছবি সফলভাবে পরিবর্তন হয়েছে।'),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ছবি পরিবর্তন করা যায়নি: $e')),
      );
    }
  }

  Future<void> _changeOwnerFrame(BuildContext context) async {
    try {
      final picker = ImagePicker();
      final XFile? pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
      );

      if (pickedFile == null) return;

      final Uint8List bytes = await pickedFile.readAsBytes();
      final originalName = pickedFile.name.toLowerCase();

      String extension;
      String contentType;

      if (originalName.endsWith('.gif')) {
        extension = 'gif';
        contentType = 'image/gif';
      } else if (originalName.endsWith('.png')) {
        extension = 'png';
        contentType = 'image/png';
      } else if (originalName.endsWith('.webp')) {
        extension = 'webp';
        contentType = 'image/webp';
      } else if (originalName.endsWith('.jpg') ||
          originalName.endsWith('.jpeg')) {
        extension = 'jpg';
        contentType = 'image/jpeg';
      } else {
        throw Exception('শুধু GIF, PNG, JPG অথবা WEBP ফ্রেম নির্বাচন করুন।');
      }

      final supabase = Supabase.instance.client;
      final fileName = 'app_owner_frame.$extension';

      await supabase.storage.from('owner-frame').uploadBinary(
            fileName,
            bytes,
            fileOptions: FileOptions(
              contentType: contentType,
              upsert: true,
            ),
          );

      final frameUrl = supabase.storage
          .from('owner-frame')
          .getPublicUrl(fileName);

      await supabase.from('app_settings').upsert({
        'key': 'owner_frame_url',
        'value': frameUrl,
        'updated_at': DateTime.now().toIso8601String(),
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'APP OWNER ফ্রেম আপলোড হয়েছে। প্রোফাইলে দেখানোর জন্য '
            'ফ্রেমটি Avatar UI-তে যুক্ত করতে হবে।',
          ),
          duration: Duration(seconds: 5),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Owner Frame আপলোড করা যায়নি: $e')),
      );
    }
  }

  Future<void> _manageHomeBanners(BuildContext context) async {
    try {
      await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => const OwnerBannerManagerScreen(),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('ব্যানার ম্যানেজ করা যায়নি: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const HomeScreen(),
          Positioned(
            right: 16,
            bottom: 90,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                FloatingActionButton.extended(
                  heroTag: 'manage_home_banners',
                  backgroundColor: const Color(0xFF8CFFB5),
                  foregroundColor: Colors.black,
                  onPressed: () => _manageHomeBanners(context),
                  icon: const Icon(Icons.collections),
                  label: const Text('হোম ব্যানার পরিবর্তন'),
                ),
                const SizedBox(height: 12),
                FloatingActionButton.extended(
                  heroTag: 'change_owner_frame',
                  backgroundColor: const Color(0xFFFFD45C),
                  foregroundColor: Colors.black,
                  onPressed: () => _changeOwnerFrame(context),
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('OWNER FRAME'),
                ),
                const SizedBox(height: 12),
                FloatingActionButton.extended(
                  heroTag: 'change_login_background',
                  backgroundColor: const Color(0xFF20D99A),
                  foregroundColor: Colors.black,
                  onPressed: () => _changeLoginBackground(context),
                  icon: const Icon(Icons.image),
                  label: const Text('লগইন ছবি পরিবর্তন'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class GoogleLoginScreen extends StatefulWidget {
  const GoogleLoginScreen({super.key});

  @override
  State<GoogleLoginScreen> createState() => _GoogleLoginScreenState();
}

class _GoogleLoginScreenState extends State<GoogleLoginScreen> {
  String? backgroundUrl;
  bool loading = true;
  bool signingIn = false;

  @override
  void initState() {
    super.initState();
    _loadBackground();
  }

  Future<void> _loadBackground() async {
    try {
      final result = await Supabase.instance.client
          .from('app_settings')
          .select('value')
          .eq('key', 'login_background_url')
          .maybeSingle();

      if (result != null) {
        backgroundUrl = result['value'] as String?;
      }
    } catch (_) {
      backgroundUrl = null;
    }

    if (mounted) {
      setState(() {
        loading = false;
      });
    }
  }

  Future<void> _googleLogin() async {
    if (signingIn) return;

    setState(() {
      signingIn = true;
    });

    try {
      await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: 'freshlive://login-callback/',
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Google Login ব্যর্থ হয়েছে: $e')),
      );
    }

    if (mounted) {
      setState(() {
        signingIn = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (backgroundUrl != null && backgroundUrl!.isNotEmpty)
            Image.network(
              backgroundUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _defaultBackground(),
            )
          else
            _defaultBackground(),

          Container(
            color: Colors.black.withValues(alpha: 0.55),
          ),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.graphic_eq,
                      size: 85,
                      color: Color(0xFF20D99A),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'FRESH LIVE',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 3,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Live Voice Chat & Party',
                      style: TextStyle(
                        fontSize: 15,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 45),
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton.icon(
                        onPressed: signingIn ? null : _googleLogin,
                        icon: signingIn
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.black,
                                ),
                              )
                            : const Icon(Icons.login),
                        label: Text(
                          signingIn
                              ? 'Please wait...'
                              : 'Continue with Google',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF20D99A),
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                      ),
                    ),
                    if (loading) ...[
                      const SizedBox(height: 20),
                      const CircularProgressIndicator(),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _defaultBackground() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF001B12),
            Color(0xFF063323),
            Color(0xFF001B12),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
    );
  }
}
