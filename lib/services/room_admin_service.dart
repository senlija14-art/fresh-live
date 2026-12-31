
import 'package:supabase_flutter/supabase_flutter.dart';

class RoomAdminService {
  RoomAdminService._();

  static final RoomAdminService instance =
      RoomAdminService._();

  SupabaseClient get _db => Supabase.instance.client;

  Future<void> muteUser({
    required String roomId,
    required String userId,
    String? reason,
  }) async {
    await _db.rpc(
      'room_mute_user',
      params: {
        'p_room_id': roomId,
        'p_user_id': userId,
        'p_reason': reason,
      },
    );
  }

  Future<void> unmuteUser({
    required String roomId,
    required String userId,
  }) async {
    await _db.rpc(
      'room_unmute_user',
      params: {
        'p_room_id': roomId,
        'p_user_id': userId,
      },
    );
  }

  Future<void> kickUser({
    required String roomId,
    required String userId,
  }) async {
    await _db.rpc(
      'room_kick_user',
      params: {
        'p_room_id': roomId,
        'p_user_id': userId,
      },
    );
  }

  Future<void> blockUser({
    required String roomId,
    required String userId,
    required String reason,
  }) async {
    await _db.rpc(
      'room_block_user',
      params: {
        'p_room_id': roomId,
        'p_user_id': userId,
        'p_reason': reason,
      },
    );
  }

  Future<void> unblockUser({
    required String roomId,
    required String userId,
  }) async {
    await _db.rpc(
      'room_unblock_user',
      params: {
        'p_room_id': roomId,
        'p_user_id': userId,
      },
    );
  }
}
