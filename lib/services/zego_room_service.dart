
import 'package:flutter/foundation.dart';
import 'package:zego_uikit_prebuilt_live_audio_room/zego_uikit_prebuilt_live_audio_room.dart';

class ZegoRoomService {
  ZegoRoomService._();

  static final ZegoRoomService instance = ZegoRoomService._();

  static const int appId = 2141705394;

  bool _initialized = false;

  bool get isInitialized => _initialized;

  Future<void> initialize() async {
    if (_initialized) return;

    if (appId <= 0) {
      throw Exception('ZEGOCLOUD App ID সঠিক নয়।');
    }

    try {
      await ZegoUIKitPrebuiltLiveAudioRoomController()
          .setLayoutConfig(
        ZegoLiveAudioRoomLayoutConfig(
          rowConfigs: const [],
        ),
      );

      _initialized = true;
    } catch (error) {
      debugPrint('Zego initialization setup error: $error');
      rethrow;
    }
  }

  ZegoUIKitPrebuiltLiveAudioRoomConfig createRoomConfig({
    required String roomId,
    required String userId,
    required String userName,
    required int seatCount,
  }) {
    if (roomId.trim().isEmpty ||
        userId.trim().isEmpty ||
        userName.trim().isEmpty) {
      throw ArgumentError('Room এবং user তথ্য খালি রাখা যাবে না।');
    }

    if (![10, 12, 15, 20, 30].contains(seatCount)) {
      throw ArgumentError('Seat count অনুমোদিত নয়।');
    }

    return ZegoUIKitPrebuiltLiveAudioRoomConfig.host()
      ..userID = userId
      ..userName = userName
      ..roomID = roomId
      ..seatConfig = ZegoLiveAudioRoomSeatConfig(
        hostIndexes: [0],
        takeSeatIndexWhenJoining: true,
        layout: ZegoLiveAudioRoomSeatLayoutConfig(
          rowConfigs: [
            ZegoLiveAudioRoomLayoutRowConfig(
              count: seatCount,
              seatSpacing: 8,
              alignment: ZegoLiveAudioRoomLayoutAlignment.center,
            ),
          ],
        ),
      );
  }
}
