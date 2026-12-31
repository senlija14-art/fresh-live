
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/live_room.dart';

class LiveRoomService {
  LiveRoomService._();

  static final LiveRoomService instance = LiveRoomService._();

  SupabaseClient get _client => Supabase.instance.client;

  Future<List<LiveRoom>> getLiveRooms() async {
    final result = await _client
        .from('live_rooms')
        .select('*')
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(result)
        .map(LiveRoom.fromMap)
        .where((room) => room.roomId.isNotEmpty)
        .toList();
  }

  Future<LiveRoom?> getRoom(String roomId) async {
    if (roomId.trim().isEmpty) {
      throw ArgumentError('Room ID খালি রাখা যাবে না।');
    }

    final result = await _client
        .from('live_rooms')
        .select('*')
        .eq('room_id', roomId)
        .maybeSingle();

    if (result == null) return null;

    return LiveRoom.fromMap(result);
  }

  Future<void> refreshRoom(String roomId) async {
    final room = await getRoom(roomId);

    if (room == null) {
      throw Exception('রুমটি পাওয়া যায়নি।');
    }
  }
}
