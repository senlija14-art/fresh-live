import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  SupabaseService._();

  static final SupabaseService instance = SupabaseService._();

  SupabaseClient get client => Supabase.instance.client;

  User? get currentUser => client.auth.currentUser;

  String? get currentUserId => currentUser?.id;

  Stream<AuthState> get authStateChanges => client.auth.onAuthStateChange;

  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) {
    return client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
  }) {
    return client.auth.signUp(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signInWithPhone({
    required String phone,
    required String password,
  }) async {
    await client.auth.signInWithPassword(
      phone: phone.trim(),
      password: password,
    );
  }

  Future<void> signOut() {
    return client.auth.signOut();
  }

  Future<Map<String, dynamic>?> getMyProfile() async {
    final userId = currentUserId;
    if (userId == null) return null;

    final data = await client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();

    return data;
  }

  Future<Map<String, dynamic>?> getProfileById(String userId) async {
    final data = await client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();

    return data;
  }

  Future<void> updateMyProfile({
    String? displayName,
    String? photoUrl,
    String? coverPhotoUrl,
  }) async {
    final userId = currentUserId;
    if (userId == null) {
      throw const AuthException('User is not signed in.');
    }

    final updates = <String, dynamic>{};
    if (displayName != null) {
      updates['display_name'] = displayName.trim();
    }
    if (photoUrl != null) {
      updates['photo_url'] = photoUrl;
    }
    if (coverPhotoUrl != null) {
      updates['cover_photo_url'] = coverPhotoUrl;
    }
    if (updates.isEmpty) return;

    await client.from('profiles').update(updates).eq('id', userId);
  }
}
