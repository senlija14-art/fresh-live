import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../widgets/common_widgets.dart';
import '../home/main_navigation_screen.dart';
import 'login_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final client = Supabase.instance.client;

    return StreamBuilder<AuthState>(
      stream: client.auth.onAuthStateChange,
      initialData: AuthState(
        AuthChangeEvent.initialSession,
        client.auth.currentSession,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting &&
            client.auth.currentSession == null) {
          return const Scaffold(
            body: AppLoadingView(message: 'অ্যাকাউন্ট যাচাই হচ্ছে...'),
          );
        }

        final session = snapshot.data?.session ?? client.auth.currentSession;
        if (session != null) {
          return const MainNavigationScreen();
        }

        return const LoginScreen();
      },
    );
  }
}
