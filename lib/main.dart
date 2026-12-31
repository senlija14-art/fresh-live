
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/auth/auth_gate.dart';

const String supabaseProjectUrl =
    'https://udiovoxipdrdfwddtarc.supabase.co';

const String supabaseAnonKey =
    String.fromEnvironment('SUPABASE_ANON_KEY');

const int zegoAppId = 2141705394;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (supabaseAnonKey.isEmpty) {
    runApp(const FreshLiveApp(configurationError: true));
    return;
  }

  await Supabase.initialize(
    url: supabaseProjectUrl,
    anonKey: supabaseAnonKey,
  );

  runApp(const FreshLiveApp());
}

class FreshLiveApp extends StatelessWidget {
  final bool configurationError;

  const FreshLiveApp({
    super.key,
    this.configurationError = false,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fresh Live',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF6B2A8A),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFFFF9EC),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF351047),
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
      ),
      home: configurationError
          ? const SupabaseConfigurationScreen()
          : const AuthGate(),
    );
  }
}

class SupabaseConfigurationScreen extends StatelessWidget {
  const SupabaseConfigurationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Supabase public key configuration is required before starting Fresh Live.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF4B176F),
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
