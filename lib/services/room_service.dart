
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/room_seat.dart';
import '../models/room_member.dart';

class RoomService {
  RoomService._();

  static final RoomService instance = RoomService._();

  SupabaseClient get _db => Supabase.instance.client;

  String get currentUserId {
    final user = _db.auth.currentUser;
    if (user == null) {
      throw Exception('Please login first');
    }
    return user.id;
  }

  // Find the existing room owned by the current user.
  // Supports common owner column names.
  Future<Map<String, dynamic>?> getMyPermanentRoom() async {
    final userId = currentUserId;

    const ownerColumns = [
      'owner_id',
      'created_by',
      'user_id',
      'host_id',
    ];

    for (final column in ownerColumns) {
      try {
        final result = await _db
            .from('live_rooms')
            .select()
            .eq(column, userId)
            .limit(1)
            .maybeSingle();

        if (result != null) return result;
      } catch (_) {
        // Try the next supported owner column.
      }
    }

    return null;
  }

  Future<String?> getMyPermanentRoomId() async {
    final room = await getMyPermanentRoom();
    final id = room?['room_id']?.toString();
    return id == null || id.isEmpty ? null : id;
  }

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

    return result.map((item) => RoomMember.fromMap(item)).toList();
  }

  Future<void> joinRoom(String roomId) async {
    currentUserId;

    await _db.rpc(
      'join_live_room',
      params: {'p_room_id': roomId},
    );
  }

  Future<void> leaveRoom(String roomId) async {
    if (_db.auth.currentUser == null) return;

    await _db.rpc(
      'leave_live_room',
      params: {'p_room_id': roomId},
    );

    // Do not delete or close the permanent room.
  }

  Future<void> closeRoomIfEmpty(String roomId) async {
    // Permanent rooms must remain saved even when empty.
    // Deliberately do not call close_room_if_empty.
  }
}
