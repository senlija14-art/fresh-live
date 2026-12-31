
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/gift.dart';
import '../models/gift_transaction.dart';

class GiftService {
  GiftService._();

  static final GiftService instance = GiftService._();

  SupabaseClient get _db => Supabase.instance.client;

  Future<List<Gift>> getGifts() async {
    final result = await _db
        .from('gifts')
        .select()
        .eq('is_active', true)
        .order('coin_price');

    return result.map((item) => Gift.fromMap(item)).toList();
  }

  Future<List<GiftTransaction>> getSentGifts() async {
    final user = _db.auth.currentUser;
    if (user == null) throw Exception('Please login first');

    final result = await _db
        .from('gift_transactions')
        .select()
        .eq('sender_id', user.id)
        .order('created_at', ascending: false);

    return result
        .map((item) => GiftTransaction.fromMap(item))
        .toList();
  }

  Future<List<GiftTransaction>> getReceivedGifts() async {
    final user = _db.auth.currentUser;
    if (user == null) throw Exception('Please login first');

    final result = await _db
        .from('gift_transactions')
        .select()
        .eq('receiver_id', user.id)
        .order('created_at', ascending: false);

    return result
        .map((item) => GiftTransaction.fromMap(item))
        .toList();
  }
}
