import 'dart:async';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class RoomDataService {
  RoomDataService._();

  static final RoomDataService instance = RoomDataService._();

  final SupabaseClient _supabase = Supabase.instance.client;

  String? get currentUserId => _supabase.auth.currentUser?.id;

  // --------------------------------------------------
  // USER PROFILE
  // --------------------------------------------------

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

    if (existing != null) {
      return Map<String, dynamic>.from(existing);
    }

    final metadata = user.userMetadata ?? {};

    final name = (
      metadata['full_name'] ??
      metadata['name'] ??
      user.email?.split('@').first ??
      'Fresh Live User'
    ).toString();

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
      'selected_frame': '',
    }).select().single();
  }

  // --------------------------------------------------
  // LIVE ROOM
  // --------------------------------------------------

  Future<List<Map<String, dynamic>>> getLiveRooms() async {
    final rows = await _supabase
        .from('live_rooms')
        .select()
        .limit(100);

    final rooms = List<Map<String, dynamic>>.from(rows);

    if (rooms.isEmpty) return [];

    final ownerIds = rooms
        .map((room) => room['owner_id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();

    final publicIds = <String, String>{};

    if (ownerIds.isNotEmpty) {
      final publicIdRows = await _supabase
          .from('user_public_ids')
          .select('user_id, public_id')
          .inFilter('user_id', ownerIds);

      for (final row in publicIdRows) {
        publicIds[row['user_id'].toString()] =
            row['public_id'].toString();
      }
    }

    // Keep every database room visible, even if its owner does not yet
    // have a public ID record. A missing public ID must not hide a room.
    return rooms.map((room) {
      final roomData = Map<String, dynamic>.from(room);
      final ownerId = roomData['owner_id']?.toString() ?? '';
      roomData['public_id'] = publicIds[ownerId] ?? '—';
      return roomData;
    }).toList();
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

  // Rooms are persistent. Leaving a room must never delete its database
  // record; the owner can return to the same room from the Home screen.
  // This method remains for compatibility with existing RoomScreen calls.
  Future<void> closeLiveRoom(String roomId) async {
    // Intentionally do nothing. A room is removed only through an explicit
    // future owner-management action, not when its owner leaves the room.
  }

  // --------------------------------------------------
  // ROOM IMAGE UPLOAD / CHANGE
  // --------------------------------------------------

  Future<String> uploadRoomImage({
    required String roomId,
    required XFile image,
  }) async {
    final userId = currentUserId;

    if (userId == null) {
      throw Exception('প্রথমে লগইন করুন।');
    }

    if (roomId.trim().isEmpty) {
      throw Exception('রুমের ID পাওয়া যায়নি।');
    }

    final owner = await isRoomOwner(roomId);

    if (!owner) {
      throw Exception('শুধু রুমের মালিক ছবি পরিবর্তন করতে পারবেন।');
    }

    final Uint8List bytes = await image.readAsBytes();

    if (bytes.isEmpty) {
      throw Exception('ছবিটি খালি। অন্য ছবি নির্বাচন করুন।');
    }

    if (bytes.length > 8 * 1024 * 1024) {
      throw Exception('ছবির সাইজ ৮ MB-এর কম হতে হবে।');
    }

    String fileExtension = image.name.split('.').last.toLowerCase();

    if (!['jpg', 'jpeg', 'png', 'webp'].contains(fileExtension)) {
      fileExtension = 'jpg';
    }

    String contentType;

    switch (fileExtension) {
      case 'png':
        contentType = 'image/png';
        break;
      case 'webp':
        contentType = 'image/webp';
        break;
      default:
        contentType = 'image/jpeg';
    }

    final fileName =
        '${DateTime.now().millisecondsSinceEpoch}.$fileExtension';

    final storagePath = '$userId/$roomId/$fileName';

    await _supabase.storage
        .from('room-images')
        .uploadBinary(
          storagePath,
          bytes,
          fileOptions: FileOptions(
            contentType: contentType,
            upsert: false,
          ),
        );

    final publicUrl = _supabase.storage
        .from('room-images')
        .getPublicUrl(storagePath);

    await _supabase
        .from('live_rooms')
        .update({
          'room_image_url': publicUrl,
        })
        .eq('room_id', roomId)
        .eq('owner_id', userId);

    return publicUrl;
  }

  Future<String?> getRoomImageUrl(String roomId) async {
    final room = await getLiveRoom(roomId);

    final url = room?['room_image_url']?.toString();

    if (url == null || url.trim().isEmpty) {
      return null;
    }

    return url;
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

    if (room != null && room['owner_id']?.toString() == id) {
      return true;
    }

    return isRoomAdmin(roomId);
  }

  Future<bool> isRoomOwner(String roomId) async {
    final id = currentUserId;
    if (id == null) return false;

    final room = await getLiveRoom(roomId);

    return room?['owner_id']?.toString() == id;
  }

  // --------------------------------------------------
  // ROOM ADMIN
  // --------------------------------------------------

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

    return rows
        .map<String>((row) => row['user_id'].toString())
        .toSet();
  }

  Stream<List<Map<String, dynamic>>> watchRoomMutes(String roomId) {
    return _supabase
        .from('room_mutes')
        .stream(primaryKey: ['room_id', 'user_id'])
        .eq('room_id', roomId)
        .map((rows) => rows
            .map((row) => Map<String, dynamic>.from(row))
            .toList());
  }

  Future<bool> isBlockedFromRoom(String roomId) async {
    final result = await _supabase.rpc(
      'is_room_member_blocked',
      params: {'p_room_id': roomId},
    );

    return result == true;
  }

  Future<void> blockRoomMember({
    required String roomId,
    required String userId,
  }) async {
    await _supabase.rpc('block_room_member', params: {
      'p_room_id': roomId,
      'p_target_user': userId,
    });
  }

  Future<void> addRoomVip({
    required String roomId,
    required String userId,
  }) async {
    await _supabase.rpc('add_room_vip', params: {
      'p_room_id': roomId,
      'p_target_user': userId,
    });
  }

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

  // --------------------------------------------------
  // ROOM SEATS
  // --------------------------------------------------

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
    final id = currentUserId;

    if (id == null) {
      throw Exception('লগইন করা নেই।');
    }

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
            .map((row) => Map<String, dynamic>.from(row))
            .toList());
  }

  // --------------------------------------------------
  // USER PROFILES FOR ROOM
  // --------------------------------------------------

  Future<Map<String, Map<String, dynamic>>> getProfiles(
    List<String> userIds,
  ) async {
    if (userIds.isEmpty) return {};

    final rows = await _supabase
        .from('profiles')
        .select(
          'user_id, display_name, photo_url, cover_photo_url, '
          'coin_balance, sending_level, receiving_level, selected_frame',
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
      profile['selected_frame'] ??= '';

      result[id] = profile;
    }

    return result;
  }

  // --------------------------------------------------
  // ROOM CHAT AND HI
  // --------------------------------------------------

  Stream<List<Map<String, dynamic>>> watchRoomMessages(
    String roomId,
  ) {
    return _supabase
        .from('room_messages')
        .stream(primaryKey: ['id'])
        .eq('room_id', roomId)
        .order('created_at')
        .map((rows) => rows
            .map((row) => Map<String, dynamic>.from(row))
            .toList());
  }

  Future<void> sendRoomMessage({
    required String roomId,
    required String message,
    required String displayName,
  }) async {
    final id = currentUserId;

    if (id == null) {
      throw Exception('প্রথমে লগইন করুন।');
    }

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

  Future<void> sendRoomReaction({
    required String roomId,
    required int seatNumber,
    required String emoji,
    required String displayName,
  }) async {
    final cleanEmoji = emoji.trim();
    if (cleanEmoji.isEmpty) return;
    if (seatNumber < 1) {
      throw Exception('ইমোজি পাঠানোর জন্য আগে সিটে বসুন।');
    }
    await sendRoomMessage(
      roomId: roomId,
      displayName: displayName,
      message: '::reaction::$seatNumber::$cleanEmoji',
    );
  }

  Future<void> sendRoomHi({
    required String roomId,
    required String displayName,
  }) async {
    await sendRoomMessage(
      roomId: roomId,
      displayName: displayName,
      message: '👋 Hi!',
    );
  }

  // --------------------------------------------------
  // GIFTS
  // --------------------------------------------------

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

  // --------------------------------------------------
  // FOLLOW / UNFOLLOW
  // --------------------------------------------------

  Future<void> followUser(String userId) async {
    if (currentUserId == null) {
      throw Exception('প্রথমে লগইন করুন।');
    }

    await _supabase.rpc(
      'fresh_follow_user',
      params: {'p_following_id': userId},
    );
  }

  Future<void> unfollowUser(String userId) async {
    if (currentUserId == null) {
      throw Exception('প্রথমে লগইন করুন।');
    }

    await _supabase.rpc(
      'fresh_unfollow_user',
      params: {'p_following_id': userId},
    );
  }

  Future<bool> isFollowing(String userId) async {
    final id = currentUserId;
    if (id == null) return false;

    final row = await _supabase
        .from('user_follows')
        .select('id')
        .eq('follower_id', id)
        .eq('following_id', userId)
        .maybeSingle();

    return row != null;
  }

  Future<List<Map<String, dynamic>>> getFollowers(
    String userId,
  ) async {
    final rows = await _supabase
        .from('user_follows')
        .select('follower_id, created_at')
        .eq('following_id', userId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(rows);
  }

  Future<List<Map<String, dynamic>>> getFollowing(
    String userId,
  ) async {
    final rows = await _supabase
        .from('user_follows')
        .select('following_id, created_at')
        .eq('follower_id', userId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(rows);
  }

  // --------------------------------------------------
  // ROOM SETTINGS
  // --------------------------------------------------

  Future<void> updateRoomSettings({
    required String roomId,
    String? roomMode,
    String? theme,
    String? background,
    String? announcement,
    bool? isLocked,
  }) async {
    await _supabase.rpc(
      'fresh_update_room_settings',
      params: {
        'p_room_id': roomId,
        'p_room_mode': roomMode,
        'p_theme': theme,
        'p_background': background,
        'p_announcement': announcement,
        'p_is_locked': isLocked,
      },
    );
  }

  Future<void> updateRoomMode({
    required String roomId,
    required String partyMode,
    required int micCount,
    required String accessMode,
  }) async {
    if (currentUserId == null) {
      throw Exception('প্রথমে লগইন করুন।');
    }

    const allowedCounts = [8, 10, 12, 15, 16, 20];
    if (!allowedCounts.contains(micCount)) {
      throw Exception('সিটের সংখ্যা সঠিক নয়।');
    }

    await _supabase.rpc(
      'fresh_update_room_mode',
      params: {
        'p_room_id': roomId,
        'p_party_mode': partyMode,
        'p_mic_count': micCount,
        'p_access_mode': accessMode,
      },
    );
  }

  Future<Map<String, dynamic>?> getRoomSettings(
    String roomId,
  ) async {
    final row = await _supabase
        .from('room_settings')
        .select()
        .eq('room_id', roomId)
        .maybeSingle();

    return row == null ? null : Map<String, dynamic>.from(row);
  }

  Stream<List<Map<String, dynamic>>> watchRoomSettings(
    String roomId,
  ) {
    return _supabase
        .from('room_settings')
        .stream(primaryKey: ['room_id'])
        .eq('room_id', roomId)
        .map((rows) => rows
            .map((row) => Map<String, dynamic>.from(row))
            .toList());
  }

  // --------------------------------------------------
  // RED PACK
  // --------------------------------------------------

  Future<String> createRedPacket({
    required String roomId,
    required int totalCoins,
    required int totalClaims,
    String message = '',
  }) async {
    final result = await _supabase.rpc(
      'fresh_create_red_packet',
      params: {
        'p_room_id': roomId,
        'p_total_coins': totalCoins,
        'p_total_claims': totalClaims,
        'p_message': message,
      },
    );

    if (result is Map && result['packet_id'] != null) {
      return result['packet_id'].toString();
    }

    throw Exception('Red Pack তৈরি করা যায়নি।');
  }

  Future<Map<String, dynamic>> claimRedPacket(
    String packetId,
  ) async {
    final result = await _supabase.rpc(
      'fresh_claim_red_packet',
      params: {'p_packet_id': packetId},
    );

    if (result is Map) {
      return Map<String, dynamic>.from(result);
    }

    throw Exception('Red Pack Claim করা যায়নি।');
  }

  Future<List<Map<String, dynamic>>> getRoomRedPackets(
    String roomId,
  ) async {
    final rows = await _supabase
        .from('room_red_packets')
        .select()
        .eq('room_id', roomId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(rows);
  }

  Stream<List<Map<String, dynamic>>> watchRoomRedPackets(
    String roomId,
  ) {
    return _supabase
        .from('room_red_packets')
        .stream(primaryKey: ['id'])
        .eq('room_id', roomId)
        .order('created_at', ascending: false)
        .map((rows) => rows
            .map((row) => Map<String, dynamic>.from(row))
            .toList());
  }

  // --------------------------------------------------
  // TREASURE CHEST
  // --------------------------------------------------

  Future<String> createTreasureChest({
    required String roomId,
    required int totalCoins,
    required int totalWinners,
  }) async {
    final result = await _supabase.rpc(
      'fresh_create_treasure',
      params: {
        'p_room_id': roomId,
        'p_total_coins': totalCoins,
        'p_total_winners': totalWinners,
      },
    );

    if (result is Map && result['chest_id'] != null) {
      return result['chest_id'].toString();
    }

    throw Exception('Treasure Chest তৈরি করা যায়নি।');
  }

  Future<Map<String, dynamic>> claimTreasureChest(
    String chestId,
  ) async {
    final result = await _supabase.rpc(
      'fresh_claim_treasure',
      params: {'p_chest_id': chestId},
    );

    if (result is Map) {
      return Map<String, dynamic>.from(result);
    }

    throw Exception('Treasure Chest Claim করা যায়নি।');
  }

  Future<List<Map<String, dynamic>>> getRoomTreasureChests(
    String roomId,
  ) async {
    final rows = await _supabase
        .from('room_treasure_chests')
        .select()
        .eq('room_id', roomId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(rows);
  }

  Stream<List<Map<String, dynamic>>> watchRoomTreasureChests(
    String roomId,
  ) {
    return _supabase
        .from('room_treasure_chests')
        .stream(primaryKey: ['id'])
        .eq('room_id', roomId)
        .order('created_at', ascending: false)
        .map((rows) => rows
            .map((row) => Map<String, dynamic>.from(row))
            .toList());
  }

  // --------------------------------------------------
  // ROOM GAMES
  // --------------------------------------------------

  Future<String> createRoomGame({
    required String roomId,
    required String gameType,
  }) async {
    final result = await _supabase.rpc(
      'fresh_create_room_game',
      params: {
        'p_room_id': roomId,
        'p_game_type': gameType,
      },
    );

    if (result is Map && result['game_id'] != null) {
      return result['game_id'].toString();
    }

    throw Exception('গেম তৈরি করা যায়নি।');
  }

  Future<void> joinRoomGame(String gameId) async {
    await _supabase.rpc(
      'fresh_join_room_game',
      params: {'p_game_id': gameId},
    );
  }

  Future<List<Map<String, dynamic>>> getRoomGames(
    String roomId,
  ) async {
    final rows = await _supabase
        .from('room_game_sessions')
        .select()
        .eq('room_id', roomId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(rows);
  }

  Stream<List<Map<String, dynamic>>> watchRoomGames(
    String roomId,
  ) {
    return _supabase
        .from('room_game_sessions')
        .stream(primaryKey: ['id'])
        .eq('room_id', roomId)
        .order('created_at', ascending: false)
        .map((rows) => rows
            .map((row) => Map<String, dynamic>.from(row))
            .toList());
  }

  Future<List<Map<String, dynamic>>> getGamePlayers(
    String gameId,
  ) async {
    final rows = await _supabase
        .from('room_game_players')
        .select()
        .eq('game_id', gameId)
        .order('joined_at');

    return List<Map<String, dynamic>>.from(rows);
  }

  // --------------------------------------------------
  // PK BATTLE
  // --------------------------------------------------

  Future<String> createRoomPk({
    required String roomId,
    String? opponentRoomId,
  }) async {
    final result = await _supabase.rpc(
      'fresh_create_room_pk',
      params: {
        'p_room_id': roomId,
        'p_opponent_room_id': opponentRoomId,
      },
    );

    if (result is Map && result['pk_id'] != null) {
      return result['pk_id'].toString();
    }

    throw Exception('PK তৈরি করা যায়নি।');
  }

  Future<List<Map<String, dynamic>>> getRoomPkSessions(
    String roomId,
  ) async {
    final rows = await _supabase
        .from('room_pk_sessions')
        .select()
        .eq('room_id', roomId)
        .order('created_at', ascending: false);

    return List<Map<String, dynamic>>.from(rows);
  }

  Stream<List<Map<String, dynamic>>> watchRoomPkSessions(
    String roomId,
  ) {
    return _supabase
        .from('room_pk_sessions')
        .stream(primaryKey: ['id'])
        .eq('room_id', roomId)
        .order('created_at', ascending: false)
        .map((rows) => rows
            .map((row) => Map<String, dynamic>.from(row))
            .toList());
  }

  // --------------------------------------------------
  // ROOM MUSIC
  // --------------------------------------------------

  Future<String> addRoomMusic({
    required String roomId,
    required String title,
    required String artist,
    required String audioUrl,
  }) async {
    final result = await _supabase.rpc(
      'fresh_add_room_music',
      params: {
        'p_room_id': roomId,
        'p_title': title,
        'p_artist': artist,
        'p_audio_url': audioUrl,
      },
    );

    if (result is Map && result['music_id'] != null) {
      return result['music_id'].toString();
    }

    throw Exception('মিউজিক Queue-তে যোগ করা যায়নি।');
  }

  Future<List<Map<String, dynamic>>> getRoomMusicQueue(
    String roomId,
  ) async {
    final rows = await _supabase
        .from('room_music_queue')
        .select()
        .eq('room_id', roomId)
        .order('created_at');

    return List<Map<String, dynamic>>.from(rows);
  }

  Stream<List<Map<String, dynamic>>> watchRoomMusicQueue(
    String roomId,
  ) {
    return _supabase
        .from('room_music_queue')
        .stream(primaryKey: ['id'])
        .eq('room_id', roomId)
        .order('created_at')
        .map((rows) => rows
            .map((row) => Map<String, dynamic>.from(row))
            .toList());
  }
}
