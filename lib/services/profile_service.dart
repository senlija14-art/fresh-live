import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_user.dart';

class ProfileService {
  ProfileService._();

  static final ProfileService instance = ProfileService._();

  SupabaseClient get _client => Supabase.instance.client;

  Future<AppUser?> getCurrentProfile() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final result = await _client
        .from('profiles')
        .select(
          'id, display_name, public_id, level, coin_balance, photo_url, '
          'cover_photo_url, sending_level, receiving_level, selected_frame',
        )
        .eq('id', user.id)
        .maybeSingle();

    if (result == null) return null;
    return AppUser.fromMap(result);
  }

  Future<AppUser> updateProfile({
    String? displayName,
    String? photoUrl,
    String? coverPhotoUrl,
    String? selectedFrame,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('লগইন করা নেই');
    }

    final updates = <String, dynamic>{};

    if (displayName != null) {
      final value = displayName.trim();
      if (value.isEmpty) {
        throw ArgumentError('নাম খালি রাখা যাবে না');
      }
      updates['display_name'] = value;
    }

    if (photoUrl != null) updates['photo_url'] = photoUrl;
    if (coverPhotoUrl != null) {
      updates['cover_photo_url'] = coverPhotoUrl;
    }
    if (selectedFrame != null) {
      updates['selected_frame'] = selectedFrame;
    }

    if (updates.isEmpty) {
      final current = await getCurrentProfile();
      if (current == null) {
        throw const AuthException('প্রোফাইল পাওয়া যায়নি');
      }
      return current;
    }

    await _client.from('profiles').update(updates).eq('id', user.id);

    final updated = await getCurrentProfile();
    if (updated == null) {
      throw const AuthException('প্রোফাইল আপডেটের পর পাওয়া যায়নি');
    }
    return updated;
  }

  Future<void> ensureProfileExists({
    required String displayName,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw const AuthException('লগইন করা নেই');
    }

    final existing = await _client
        .from('profiles')
        .select('id')
        .eq('id', user.id)
        .maybeSingle();

    if (existing != null) return;

    await _client.from('profiles').insert({
      'id': user.id,
      'display_name': displayName.trim().isEmpty
          ? 'Fresh Live User'
          : displayName.trim(),
    });
  }
}
