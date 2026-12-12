
import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

class RoomDataService {
  RoomDataService._();

  static final RoomDataService instance = RoomDataService._();

  final SupabaseClient _supabase = Supabase.instance.client;

  String? get currentUserId => _supabase.auth.currentUser?.id;

  String get publicUserId {
    final id = currentUserId;
    if (id == null) return 'Guest';
    return id.replaceAll('-', '').substring(0, 8).toUpperCase();
  }

  Future<Map<String, dynamic>> ensureProfile() async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      throw Exception('প্রথমে Google দিয়ে লগইন করুন।');
    }

    final existing = await _supabase
        .from('profiles')
        .select()
        .eq('user_id', user.id)
        .maybeSingle();

    if (existing != null) {
      return existing;
    }

    final metadata = user.userMetadata ?? {};
    final name = (metadata['full_name'] ??
            metadata['name'] ??
            user.email?.split('@').first ??
            'Fresh Live User')
        .toString();

    final photo = metadata['avatar_url'] ?? metadata['picture'];

    final created = await _supabase
        .from('profiles')
        .insert({
          'user_id': user.id,
          'display_name': name,
          'photo_url': photo?.toString(),
          'level': 1,
        })
        .select()
        .single();

    return created;
  }

  Future<List<Map<String, dynamic>>> getRoomSeats(
    String roomId,
  ) async {
    final rows = await _supabase
        .from('room_seats')
        .select('room_id, seat_number, user_id')
        .eq('room_id', roomId)
        .order('seat_number');

    return List<Map<String, dynamic>>.from(rows);
  }

  Future<void> takeSeat({
    required String roomId,
    required int seatNumber,
  }) async {
    final userId = currentUserId;

    if (userId == null) {
      throw Exception('লগইন করা নেই।');
    }

    await _supabase
        .from('room_seats')
        .delete()
        .eq('room_id', roomId)
        .eq('user_id', userId);

    await _supabase.from('room_seats').insert({
      'room_id': roomId,
      'seat_number': seatNumber,
      'user_id': userId,
    });
  }

  Future<void> leaveSeat(String roomId) async {
    final userId = currentUserId;
    if (userId == null) return;

    await _supabase
        .from('room_seats')
        .delete()
        .eq('room_id', roomId)
        .eq('user_id', userId);
  }

  Stream<List<Map<String, dynamic>>> watchRoomSeats(
    String roomId,
  ) {
    return _supabase
        .from('room_seats')
        .stream(primaryKey: ['room_id', 'seat_number'])
        .eq('room_id', roomId)
        .order('seat_number')
        .map(
          (rows) => rows
              .map((row) => Map<String, dynamic>.from(row))
              .toList(),
        );
  }

  Future<Map<String, Map<String, dynamic>>> getProfiles(
    List<String> userIds,
  ) async {
    if (userIds.isEmpty) return {};

    final rows = await _supabase
        .from('profiles')
        .select('user_id, display_name, photo_url, level, coin_balance')
        .inFilter('user_id', userIds);

    final result = <String, Map<String, dynamic>>{};

    for (final row in rows) {
      final profile = Map<String, dynamic>.from(row);
      result[profile['user_id'].toString()] = profile;
    }

    return result;
  }

  // গিফট পাঠালে প্রেরকের কয়েন কাটবে
  // এবং গ্রহণকারীর কয়েন যোগ হবে।
  Future<Map<String, dynamic>> sendGift({
    required String receiverId,
    required String roomId,
    required String giftName,
    required int coinAmount,
  }) async {
    final result = await _supabase.rpc(
      'send_room_gift',
      params: {
        'p_receiver_id': receiverId,
        'p_room_id': roomId,
        'p_gift_name': giftName,
        'p_coin_amount': coinAmount,
      },
    );

    if (result is Map) {
      return Map<String, dynamic>.from(result);
    }

    throw Exception('গিফট পাঠানোর ফলাফল পাওয়া যায়নি।');
  }
}
