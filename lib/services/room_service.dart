
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/room_seat.dart';
import '../models/room_member.dart';

class RoomService {
  RoomService._();

  static final RoomService instance = RoomService._();

  SupabaseClient get _db => Supabase.instance.client;

  String get _userId {
    final user = _db.auth.currentUser;
    if (user == null) {
      throw Exception('Please login first.');
    }
    return user.id;
  }

  Future<Map<String, dynamic>?> getMyPermanentRoom() async {
    _userId;

    final result = await _db.rpc('get_my_permanent_room');

    if (result is List && result.isNotEmpty) {
      return Map<String, dynamic>.from(result.first);
    }

    if (result is Map) {
      return Map<String, dynamic>.from(result);
    }

    return null;
  }

  Future<String?> getMyPermanentRoomId() async {
    final room = await getMyPermanentRoom();
    final id = room?['room_id']?.toString();

    if (id == null || id.trim().isEmpty) return null;

    return id;
  }

  Future<List<RoomSeat>> getSeats(String roomId) async {
    if (roomId.trim().isEmpty) {
      throw Exception('Room ID is missing.');
    }

    final result = await _db.rpc(
      'get_room_seats',
      params: {'p_room_id': roomId},
    );

    return (result as List)
        .map((item) => RoomSeat.fromMap(
              Map<String, dynamic>.from(item),
            ))
        .toList();
  }

  Future<void> takeSeat({
    required String roomId,
    required int seatNumber,
  }) async {
    _userId;

    if (roomId.trim().isEmpty) {
      throw Exception('Room ID is missing.');
    }

    if (seatNumber < 1) {
      throw Exception('Invalid seat number.');
    }

    await _db.rpc(
      'take_room_seat',
      params: {
        'p_room_id': roomId,
        'p_seat_number': seatNumber,
      },
    );
  }

  Future<void> leaveSeat(String roomId) async {
    if (_db.auth.currentUser == null) return;

    if (roomId.trim().isEmpty) {
      throw Exception('Room ID is missing.');
    }

    await _db.rpc(
      'leave_room_seat',
      params: {'p_room_id': roomId},
    );
  }

  Future<List<RoomMember>> getMembers(String roomId) async {
    if (roomId.trim().isEmpty) {
      throw Exception('Room ID is missing.');
    }

    final result = await _db
        .from('live_room_members')
        .select('room_id, user_id, last_seen')
        .eq('room_id', roomId)
        .order('last_seen');

    if (result.isEmpty) return [];

    final members = List<Map<String, dynamic>>.from(result);

    final userIds = members
        .map((member) => member['user_id'].toString())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();

    if (userIds.isEmpty) return [];

    final profiles = await _db
        .from('profiles')
        .select('id, display_name, photo_url')
        .inFilter('id', userIds);

    final profileMap = <String, Map<String, dynamic>>{};

    for (final profile in profiles) {
      final data = Map<String, dynamic>.from(profile);
      profileMap[data['id'].toString()] = data;
    }

    final room = await _db
        .from('live_rooms')
        .select('owner_id')
        .eq('room_id', roomId)
        .maybeSingle();

    final ownerId = room?['owner_id']?.toString();

    return members.map((member) {
      final userId = member['user_id'].toString();
      final profile = profileMap[userId];

      return RoomMember(
        id: userId,
        roomId: roomId,
        userId: userId,
        userName:
            (profile?['display_name'] ?? 'User').toString(),
        userPhoto: profile?['photo_url']?.toString(),
        role: userId == ownerId ? 'host' : 'audience',
        joinedAt: DateTime.tryParse(
              member['last_seen']?.toString() ?? '',
            ) ??
            DateTime.fromMillisecondsSinceEpoch(0),
      );
    }).toList();
  }

  Future<void> joinRoom(String roomId) async {
    _userId;

    await _db.rpc(
      'join_live_room',
      params: {'p_room_id': roomId.trim()},
    );
  }

  Future<void> leaveRoom(String roomId) async {
    if (_db.auth.currentUser == null ||
        roomId.trim().isEmpty) {
      return;
    }

    await leaveSeat(roomId);

    await _db.rpc(
      'leave_live_room',
      params: {'p_room_id': roomId.trim()},
    );
  }

  Future<void> closeRoomIfEmpty(String roomId) async {
    if (roomId.trim().isEmpty) return;

    final members = await _db
        .from('live_room_members')
        .select('user_id')
        .eq('room_id', roomId);

    if (members.isNotEmpty) return;
  }
}
