import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase service for the Fresh Live Greedy Game.
///
/// Required database objects (create these in Supabase SQL Editor if they do
/// not already exist):
///   - greedy_game_rooms
///   - greedy_game_bets
///   - profiles (user_id, coin_balance, display_name, photo_url)
///   - user_public_ids (user_id, public_id)
///
/// Required RPC functions and argument names:
///   greedy_join(p_room_id text)
///   greedy_start_round(p_room_id text)
///   greedy_finish_round(p_room_id text)
///   greedy_place_bet(p_room_id text, p_option_key text, p_coin_amount bigint)
///
/// The RPCs must perform coin deduction, payout and round locking atomically
/// on the server. Do not deduct coins in the Flutter client.
class GreedyGameService {
  GreedyGameService({SupabaseClient? client})
      : _db = client ?? Supabase.instance.client;

  final SupabaseClient _db;

  String? get currentUserId => _db.auth.currentUser?.id;

  Future<Map<String, dynamic>> joinRoom(String roomId) async {
    _requireLogin();
    final result = await _db.rpc(
      'greedy_join',
      params: {'p_room_id': roomId},
    );
    if (result is Map) return Map<String, dynamic>.from(result);
    // Some SQL functions return void; fetch the room row in that case.
    return getRoom(roomId);
  }

  Future<Map<String, dynamic>> getRoom(String roomId) async {
    final row = await _db
        .from('greedy_game_rooms')
        .select()
        .eq('room_id', roomId)
        .single();
    return Map<String, dynamic>.from(row);
  }

  Future<int> getCoinBalance() async {
    final id = _requireLogin();
    final row = await _db
        .from('profiles')
        .select('coin_balance')
        .eq('user_id', id)
        .maybeSingle();
    return (row?['coin_balance'] as num?)?.toInt() ?? 0;
  }

  Future<List<Map<String, dynamic>>> getRoundBets({
    required String roomId,
    required int roundNo,
  }) async {
    final rows = await _db
        .from('greedy_game_bets')
        .select('user_id,option_key,coin_amount,payout,created_at')
        .eq('room_id', roomId)
        .eq('round_no', roundNo);
    return (rows as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
  }

  Future<void> startRound(String roomId) async {
    _requireLogin();
    await _db.rpc(
      'greedy_start_round',
      params: {'p_room_id': roomId},
    );
  }

  Future<void> finishRound(String roomId) async {
    _requireLogin();
    await _db.rpc(
      'greedy_finish_round',
      params: {'p_room_id': roomId},
    );
  }

  Future<void> placeBet({
    required String roomId,
    required String optionKey,
    required int coinAmount,
  }) async {
    _requireLogin();
    if (coinAmount <= 0) {
      throw ArgumentError.value(coinAmount, 'coinAmount', 'Must be positive');
    }
    await _db.rpc(
      'greedy_place_bet',
      params: {
        'p_room_id': roomId,
        'p_option_key': optionKey,
        'p_coin_amount': coinAmount,
      },
    );
  }

  Future<List<Map<String, dynamic>>> getDailyBets() async {
    final now = DateTime.now();
    final startLocal = DateTime(now.year, now.month, now.day);
    final startUtc = startLocal.toUtc().toIso8601String();
    final rows = await _db
        .from('greedy_game_bets')
        .select('user_id,coin_amount,payout,created_at')
        .gte('created_at', startUtc);
    return (rows as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getResultHistory(String roomId) async {
    final rows = await _db
        .from('greedy_game_bets')
        .select('option_key,round_no,payout,created_at')
        .eq('room_id', roomId)
        .gt('payout', 0)
        .order('created_at', ascending: false)
        .limit(30);
    return (rows as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getProfiles(List<String> userIds) async {
    if (userIds.isEmpty) return [];
    final rows = await _db
        .from('profiles')
        .select('user_id,display_name,photo_url')
        .inFilter('user_id', userIds);
    return (rows as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getPublicIds(List<String> userIds) async {
    if (userIds.isEmpty) return [];
    final rows = await _db
        .from('user_public_ids')
        .select('user_id,public_id')
        .inFilter('user_id', userIds);
    return (rows as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
  }

  String _requireLogin() {
    final id = currentUserId;
    if (id == null) {
      throw StateError('Please log in to play Fresh Live.');
    }
    return id;
  }
}
