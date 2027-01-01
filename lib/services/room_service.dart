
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

    try {
      final result = await _db.rpc('get_my_permanent_room');

      if (result is List && result.isNotEmpty) {
        return Map<String, dynamic>.from(result.first);
      }

      if (result is Map) {
        return Map<String, dynamic>.from(result);
      }

      return null;
    } catch (e) {
      throw Exception('Could not load your permanent room: $e');
    }
  }

  Future<String?> getMyPermanentRoomId() async {
    final room = await getMyPermanentRoom();
    final id = room?['room_id']?.toString();

    if (id == null || id.trim().isEmpty) {
      return null;
    }

    return id;
  }

  Future<List<RoomSeat>> getSeats(String roomId) async {
    if (roomId.trim().isEmpty) {
      throw Exception('Room ID is missing.');
    }

    final result = await _db
        .from('room_seats')
        .select('room_id, seat_number, user_id, updated_at')
        .eq('room_id', roomId)
        .order('seat_number');

    return result
        .map<RoomSeat>(
          (item) => RoomSeat.fromMap(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();
  }

  Future<List<RoomMember>> getMembers(String roomId) async {
    if (roomId.trim().isEmpty) {
      throw Exception('Room ID is missing.');
    }

    final result = await _db
        .from('room_members')
        .select()
        .eq('room_id', roomId)
        .order('joined_at');

    return result
        .map<RoomMember>((item) => RoomMember.fromMap(item))
        .toList();
  }

  Future<void> joinRoom(String roomId) async {
    if (roomId.trim().isEmpty) {
      throw Exception('Room ID is missing.');
    }

    _userId;

    await _db.rpc(
      'join_live_room',
      params: {
        'p_room_id': roomId.trim(),
      },
    );
  }

  Future<void> leaveRoom(String roomId) async {
    if (_db.auth.currentUser == null || roomId.trim().isEmpty) {
      return;
    }

    await _db.rpc(
      'leave_live_room',
      params: {
        'p_room_id': roomId.trim(),
      },
    );
  }

  Future<void> closeRoomIfEmpty(String roomId) async {
    return;
  }
}
