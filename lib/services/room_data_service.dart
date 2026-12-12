
import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';

class RoomDataService {
  RoomDataService._();

  static final RoomDataService instance = RoomDataService._();

  final SupabaseClient _supabase = Supabase.instance.client;

  String? get currentUserId => _supabase.auth.currentUser?.id;

  Future<String> getPublicUserId() async {
    final id = currentUserId;
    if (id == null) return 'Guest';

    final row = await _supabase
        .from('user_public_ids')
        .select('public_id')
        .eq('user_id', id)
        .maybeSingle();

    return row == null ? '—' : row['public_id'].toString();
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

    if (existing != null) return existing;

    final metadata = user.userMetadata ?? {};
    final name = (metadata['full_name'] ??
            metadata['name'] ??
            user.email?.split('@').first ??
            'Fresh Live User')
        .toString();

    final photo = metadata['avatar_url'] ?? metadata['picture'];

    return await _supabase.from('profiles').insert({
      'user_id': user.id,
      'display_name': name,
      'photo_url': photo?.toString(),
      'cover_photo_url': null,
      'level': 1,
      'total_sent_coins': 0,
      'total_received_coins': 0,
      'sending_level': 0,
      'receiving_level': 0,
    }).select().single();
  }

  Future<void> createLiveRoom({
    required String roomId,
    required String roomName,
    required int seatCount,
    required String category,
    required bool isPrivate,
  }) async {
    await _supabase.rpc('create_live_room', params: {
      'p_room_id': roomId,
      'p_room_name': roomName,
      'p_seat_count': seatCount,
      'p_category': category,
      'p_is_private': isPrivate,
    });
  }

  Future<Map<String, dynamic>?> getLiveRoom(String roomId) async {
    final row = await _supabase
        .from('live_rooms')
        .select()
        .eq('room_id', roomId)
        .maybeSingle();

    return row == null ? null : Map<String, dynamic>.from(row);
  }

  Future<bool> isRoomAdmin(String roomId) async {
    final id = currentUserId;
    if (id == null) return false;

    final row = await _supabase
        .from('room_admins')
        .select('user_id')
        .eq('room_id', roomId)
        .eq('user_id', id)
        .maybeSingle();

    return row != null;
  }

  Future<bool> canManageRoom(String roomId) async {
    final id = currentUserId;
    if (id == null) return false;

    final room = await getLiveRoom(roomId);
    if (room == null) return false;

    if (room['owner_id']?.toString() == id) return true;
    return isRoomAdmin(roomId);
  }

  Future<bool> isRoomOwner(String roomId) async {
    final id = currentUserId;
    if (id == null) return false;

    final room = await getLiveRoom(roomId);
    return room?['owner_id']?.toString() == id;
  }

  Future<void> setRoomAdmin({
    required String roomId,
    required String userId,
    required bool makeAdmin,
  }) async {
    await _supabase.rpc('set_room_admin', params: {
      'p_room_id': roomId,
      'p_target_user': userId,
      'p_make_admin': makeAdmin,
    });
  }

  Future<void> setRoomMute({
    required String roomId,
    required String userId,
    required bool muted,
  }) async {
    await _supabase.rpc('set_room_mute', params: {
      'p_room_id': roomId,
      'p_target_user': userId,
      'p_muted': muted,
    });
  }

  Future<void> kickRoomMember({
    required String roomId,
    required String userId,
  }) async {
    await _supabase.rpc('kick_room_member', params: {
      'p_room_id': roomId,
      'p_target_user': userId,
    });
  }

  Future<Set<String>> getMutedUsers(String roomId) async {
    final rows = await _supabase
        .from('room_mutes')
        .select('user_id')
        .eq('room_id', roomId);

    return rows.map<String>((r) => r['user_id'].toString()).toSet();
  }

  Stream<List<Map<String, dynamic>>> watchRoomMutes(String roomId) {
    return _supabase
        .from('room_mutes')
        .stream(primaryKey: ['room_id', 'user_id'])
        .eq('room_id', roomId)
        .map((rows) => rows
            .map((r) => Map<String, dynamic>.from(r))
            .toList());
  }

  // এই রুমে বর্তমান ব্যবহারকারী ব্লক কি না
  Future<bool> isBlockedFromRoom(String roomId) async {
    final result = await _supabase.rpc(
      'is_room_member_blocked',
      params: {'p_room_id': roomId},
    );
    return result == true;
  }

  // নির্দিষ্ট রুমে সদস্য ব্লক
  Future<void> blockRoomMember({
    required String roomId,
    required String userId,
  }) async {
    await _supabase.rpc('block_room_member', params: {
      'p_room_id': roomId,
      'p_target_user': userId,
    });
  }

  // নির্দিষ্ট রুমে VIP করা
  Future<void> addRoomVip({
    required String roomId,
    required String userId,
  }) async {
    await _supabase.rpc('add_room_vip', params: {
      'p_room_id': roomId,
      'p_target_user': userId,
    });
  }

  // সদস্যের বিরুদ্ধে রিপোর্ট
  Future<void> reportRoomMember({
    required String roomId,
    required String userId,
    required String reason,
  }) async {
    await _supabase.rpc('report_room_member', params: {
      'p_room_id': roomId,
      'p_target_user': userId,
      'p_reason': reason,
    });
  }

  Future<List<Map<String, dynamic>>> getRoomSeats(String roomId) async {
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
    final id = currentUserId;
    if (id == null) throw Exception('লগইন করা নেই।');

    if (await isBlockedFromRoom(roomId)) {
      throw Exception('আপনাকে এই রুমে ব্লক করা হয়েছে।');
    }

    await _supabase
        .from('room_seats')
        .delete()
        .eq('room_id', roomId)
        .eq('user_id', id);

    await _supabase.from('room_seats').insert({
      'room_id': roomId,
      'seat_number': seatNumber,
      'user_id': id,
    });
  }

  Future<void> leaveSeat(String roomId) async {
    final id = currentUserId;
    if (id == null) return;

    await _supabase
        .from('room_seats')
        .delete()
        .eq('room_id', roomId)
        .eq('user_id', id);
  }

  Stream<List<Map<String, dynamic>>> watchRoomSeats(String roomId) {
    return _supabase
        .from('room_seats')
        .stream(primaryKey: ['room_id', 'seat_number'])
        .eq('room_id', roomId)
        .order('seat_number')
        .map((rows) => rows
            .map((r) => Map<String, dynamic>.from(r))
            .toList());
  }

  Future<Map<String, Map<String, dynamic>>> getProfiles(
    List<String> userIds,
  ) async {
    if (userIds.isEmpty) return {};

    final rows = await _supabase
        .from('profiles')
        .select(
          'user_id, display_name, photo_url, cover_photo_url, '
          'coin_balance, sending_level, receiving_level',
        )
        .inFilter('user_id', userIds);

    final idRows = await _supabase
        .from('user_public_ids')
        .select('user_id, public_id')
        .inFilter('user_id', userIds);

    final ids = <String, String>{
      for (final row in idRows)
        row['user_id'].toString(): row['public_id'].toString(),
    };

    final result = <String, Map<String, dynamic>>{};

    for (final row in rows) {
      final profile = Map<String, dynamic>.from(row);
      final id = profile['user_id'].toString();

      profile['public_id'] = ids[id] ?? '—';
      profile['sending_level'] ??= 0;
      profile['receiving_level'] ??= 0;
      profile['cover_photo_url'] ??= '';

      result[id] = profile;
    }

    return result;
  }

  Stream<List<Map<String, dynamic>>> watchRoomMessages(String roomId) {
    return _supabase
        .from('room_messages')
        .stream(primaryKey: ['id'])
        .eq('room_id', roomId)
        .order('created_at')
        .map((rows) => rows
            .map((r) => Map<String, dynamic>.from(r))
            .toList());
  }

  Future<void> sendRoomMessage({
    required String roomId,
    required String message,
    required String displayName,
  }) async {
    final id = currentUserId;
    if (id == null) throw Exception('প্রথমে লগইন করুন।');

    final clean = message.trim();
    if (clean.isEmpty) return;
    if (clean.length > 500) {
      throw Exception('মেসেজ ৫০০ অক্ষরের মধ্যে লিখুন।');
    }

    await _supabase.from('room_messages').insert({
      'room_id': roomId,
      'user_id': id,
      'display_name': displayName,
      'message': clean,
    });
  }

  Future<Map<String, dynamic>> sendGift({
    required String receiverId,
    required String roomId,
    required String giftName,
    required int coinAmount,
  }) async {
    final result = await _supabase.rpc('send_room_gift', params: {
      'p_receiver_id': receiverId,
      'p_room_id': roomId,
      'p_gift_name': giftName,
      'p_coin_amount': coinAmount,
    });

    if (result is Map) return Map<String, dynamic>.from(result);
    throw Exception('গিফট পাঠানোর ফলাফল পাওয়া যায়নি।');
  }
}
