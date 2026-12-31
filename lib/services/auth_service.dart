import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  SupabaseClient get _client => Supabase.instance.client;

  User? get currentUser => _client.auth.currentUser;

  bool get isAuthenticated => currentUser != null;

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  Future<void> signIn({
    required String identifier,
    required String password,
  }) async {
    final value = identifier.trim();
    if (value.isEmpty) {
      throw const AuthException('ইমেইল অথবা ফোন নম্বর লিখুন');
    }
    if (password.isEmpty) {
      throw const AuthException('পাসওয়ার্ড লিখুন');
    }

    if (value.contains('@')) {
      await _client.auth.signInWithPassword(
        email: value,
        password: password,
      );
    } else {
      await _client.auth.signInWithPassword(
        phone: value,
        password: password,
      );
    }
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  Future<void> sendPasswordReset(String email) async {
    final value = email.trim();
    if (!value.contains('@')) {
      throw const AuthException('সঠিক ইমেইল ঠিকানা লিখুন');
    }
    await _client.auth.resetPasswordForEmail(value);
  }

  Future<void> resendEmailVerification(String email) async {
    final value = email.trim();
    if (!value.contains('@')) {
      throw const AuthException('সঠিক ইমেইল ঠিকানা লিখুন');
    }
    await _client.auth.resend(
      type: OtpType.signup,
      email: value,
    );
  }

  Future<void> resendPhoneVerification(String phone) async {
    final value = phone.trim();
    if (value.isEmpty) {
      throw const AuthException('ফোন নম্বর লিখুন');
    }
    await _client.auth.resend(
      type: OtpType.sms,
      phone: value,
    );
  }
}
