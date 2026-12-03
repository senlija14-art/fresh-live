
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/home/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://udiovoxipdrdfwddtarc.supabase.co/rest/v1/
    anonKey: 'sb_publishable_-lhoEI92g6TiwXLQH2yhtA_hlgcPJa5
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
      home: const HomeScreen(),
    );
  }
}
