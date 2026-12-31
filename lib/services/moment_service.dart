
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/moment.dart';
import '../models/moment_comment.dart';

class MomentService {
  MomentService._();

  static final MomentService instance = MomentService._();

  SupabaseClient get _db => Supabase.instance.client;

  Future<List<Moment>> getMoments() async {
    final result = await _db
        .from('moments')
        .select()
        .order('created_at', ascending: false);

    return result.map((item) => Moment.fromMap(item)).toList();
  }

  Future<void> createMoment({
    required String caption,
    String? imageUrl,
  }) async {
    final user = _db.auth.currentUser;
    if (user == null) throw Exception('Please login first');

    await _db.from('moments').insert({
      'user_id': user.id,
      'caption': caption,
      'image_url': imageUrl,
    });
  }

  Future<void> toggleLike(String momentId) async {
    final user = _db.auth.currentUser;
    if (user == null) throw Exception('Please login first');

    final existing = await _db
        .from('moment_likes')
        .select('id')
        .eq('moment_id', momentId)
        .eq('user_id', user.id)
        .maybeSingle();

    if (existing != null) {
      await _db
          .from('moment_likes')
          .delete()
          .eq('id', existing['id']);
    } else {
      await _db.from('moment_likes').insert({
        'moment_id': momentId,
        'user_id': user.id,
      });
    }
  }

  Future<List<MomentComment>> getComments(
    String momentId,
  ) async {
    final result = await _db
        .from('moment_comments')
        .select()
        .eq('moment_id', momentId)
        .order('created_at');

    return result
        .map((item) => MomentComment.fromMap(item))
        .toList();
  }

  Future<void> addComment({
    required String momentId,
    required String content,
  }) async {
    final user = _db.auth.currentUser;
    if (user == null) throw Exception('Please login first');

    if (content.trim().isEmpty) {
      throw Exception('Comment cannot be empty');
    }

    await _db.from('moment_comments').insert({
      'moment_id': momentId,
      'user_id': user.id,
      'content': content.trim(),
    });
  }
}
