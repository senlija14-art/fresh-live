
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';

import 'screens/home/home_screen.dart';

const String ownerEmail = 'taigarbd1990@gmail.com';
const String backgroundBucket = 'login-background';
const String backgroundSettingKey = 'login_background_url';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://udiovoxipdrdfwddtarc.supabase.co',
    anonKey: 'sb_publishable_-lhoEI92g6TiwXLQH2yhtA_hlgcPJa5',
  );

  runApp(const FreshLiveApp());
}

class FreshLiveApp extends StatelessWidget {
  const FreshLiveApp({super.key});

  static const Color mainGreen = Color(0xFF008B45);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fresh Live',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF4FBF6),
        colorScheme: ColorScheme.fromSeed(
          seedColor: mainGreen,
          brightness: Brightness.light,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF003D25),
          foregroundColor: Colors.white,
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

        if (user != null) {
          final isOwner =
              (user.email ?? '').toLowerCase() == ownerEmail;

          if (isOwner) {
            return const OwnerHomeScreen();
          }

          return const HomeScreen();
        }

        return const GoogleLoginScreen();
      },
    );
  }
}

// মালিকের জন্য আলাদা ছবি পরিবর্তনের বাটন
class OwnerHomeScreen extends StatelessWidget {
  const OwnerHomeScreen({super.key});

  Future<void> changeLoginBackground(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);

    try {
      final picker = ImagePicker();

      final XFile? picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );

      if (picked == null) return;

      final user = Supabase.instance.client.auth.currentUser;

      if (user == null ||
          (user.email ?? '').toLowerCase() != ownerEmail) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('শুধু অ্যাপ মালিক ছবি পরিবর্তন করতে পারবেন'),
          ),
        );
        return;
      }

      final bytes = await picked.readAsBytes();
      final extension = picked.name.contains('.')
          ? picked.name.split('.').last.toLowerCase()
          : 'jpg';

      final contentType = extension == 'png'
          ? 'image/png'
          : extension == 'webp'
              ? 'image/webp'
              : 'image/jpeg';

      final objectPath =
          'login-background/${DateTime.now().millisecondsSinceEpoch}.$extension';

      await Supabase.instance.client.storage
          .from(backgroundBucket)
          .uploadBinary(
            objectPath,
            bytes,
            fileOptions: FileOptions(
              contentType: contentType,
              upsert: false,
            ),
          );

      final imageUrl = Supabase.instance.client.storage
          .from(backgroundBucket)
          .getPublicUrl(objectPath);

      await Supabase.instance.client
          .from('app_settings')
          .upsert({
        'key': backgroundSettingKey,
        'value': imageUrl,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });

      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'লগইন স্ক্রিনের ছবি সবার জন্য পরিবর্তন হয়েছে',
          ),
        ),
      );
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('ছবি পরিবর্তন করা যায়নি: $error'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const HomeScreen(),
        Positioned(
          right: 14,
          bottom: 90,
          child: FloatingActionButton.extended(
            heroTag: 'ownerLoginBackgroundButton',
            backgroundColor: const Color(0xFFFFD45C),
            foregroundColor: const Color(0xFF003D25),
            onPressed: () => changeLoginBackground(context),
            icon: const Icon(Icons.wallpaper),
            label: const Text(
              'লগইন ছবি পরিবর্তন',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }
}

class GoogleLoginScreen extends StatefulWidget {
  const GoogleLoginScreen({super.key});

  @override
  State<GoogleLoginScreen> createState() => _GoogleLoginScreenState();
}

class _GoogleLoginScreenState extends State<GoogleLoginScreen> {
  bool isLoading = false;
  String? backgroundUrl;

  @override
  void initState() {
    super.initState();
    loadLoginBackground();
  }

  Future<void> loadLoginBackground() async {
    try {
      final result = await Supabase.instance.client
          .from('app_settings')
          .select('value')
          .eq('key', backgroundSettingKey)
          .maybeSingle();

      if (!mounted) return;

      setState(() {
        backgroundUrl = result?['value'] as String?;
      });
    } catch (_) {
      // ছবি না থাকলে ডিফল্ট ব্যাকগ্রাউন্ড দেখাবে
    }
  }

  Future<void> signInWithGoogle() async {
    setState(() => isLoading = true);

    try {
      await Supabase.instance.client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: 'freshlive://login-callback/',
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Google Login Error: $error'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF003D25),
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (backgroundUrl != null &&
              backgroundUrl!.isNotEmpty)
            Image.network(
              backgroundUrl!,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: const Color(0xFF003D25),
                );
              },
            )
          else
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF008B45),
                    Color(0xFF003D25),
                  ],
                ),
              ),
            ),

          Container(
            color: Colors.black.withOpacity(0.55),
          ),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 105,
                      height: 105,
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.35),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFFFFD45C),
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Icons.mic,
                        size: 65,
                        color: Color(0xFFFFD45C),
                      ),
                    ),

                    const SizedBox(height: 20),

                    const Text(
                      'Fresh Live',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),

                    const SizedBox(height: 10),

                    const Text(
                      'Connect, Talk & Make Friends',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                      ),
                    ),

                    const SizedBox(height: 40),

                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton.icon(
                        onPressed:
                            isLoading ? null : signInWithGoogle,
                        icon: const Icon(Icons.login),
                        label: Text(
                          isLoading
                              ? 'Please wait...'
                              : 'Continue with Google',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor:
                              const Color(0xFF003D25),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
