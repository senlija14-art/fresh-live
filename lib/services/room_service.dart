
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/room_seat.dart';
import '../models/room_member.dart';

class RoomService {
  RoomService._();

  static final RoomService instance = RoomService._();

  SupabaseClient get _db => Supabase.instance.client;

  Future<List<RoomSeat>> getSeats(String roomId) async {
    final result = await _db
        .from('room_seats')
        .select()
        .eq('room_id', roomId)
        .order('seat_index');

    return result.map((item) => RoomSeat.fromMap(item)).toList();
  }

  Future<List<RoomMember>> getMembers(String roomId) async {
    final result = await _db
        .from('room_members')
        .select()
        .eq('room_id', roomId)
        .order('joined_at');

    return result
        .map((item) => RoomMember.fromMap(item))
        .toList();
  }

  Future<void> joinRoom(String roomId) async {
    final user = _db.auth.currentUser;
    if (user == null) throw Exception('Please login first');

    await _db.rpc(
      'join_live_room',
      params: {'p_room_id': roomId},
    );
  }

  Future<void> leaveRoom(String roomId) async {
    final user = _db.auth.currentUser;
    if (user == null) return;

    await _db.rpc(
      'leave_live_room',
      params: {'p_room_id': roomId},
    );
  }

  Future<void> closeRoomIfEmpty(String roomId) async {
    await _db.rpc(
      'close_room_if_empty',
      params: {'p_room_id': roomId},
    );
  }
}
