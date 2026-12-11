import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:zego_express_engine_for_uikit/zego_express_engine.dart';

class ZegoService {
  ZegoService._();

  static final ZegoService instance = ZegoService._();

  static const int appID = 2141705394;

  static const String appSign =
      String.fromEnvironment('ZEGO_APP_SIGN');

  bool _engineCreated = false;
  bool _joined = false;
  bool _publishing = false;

  String? _roomID;
  String? _localUserID;
  String? _localStreamID;

  final Set<String> _remoteStreams = {};

  bool get isJoined => _joined;
  bool get isPublishing => _publishing;

  Future<void> initialize() async {
    if (_engineCreated) return;

    if (appSign.isEmpty) {
      throw Exception(
        'ZEGO_APP_SIGN পাওয়া যায়নি। GitHub Secret পরীক্ষা করুন।',
      );
    }

    await ZegoExpressEngine.createEngineWithProfile(
      ZegoEngineProfile(
        appID,
        ZegoScenario.Default,
        appSign: appSign,
      ),
    );

    _engineCreated = true;
    debugPrint('ZEGOCLOUD Engine initialized.');
  }

  Future<void> joinRoom({
    required String roomID,
    required String userID,
    required String userName,
    bool publishImmediately = false,
  }) async {
    if (_joined && _roomID == roomID) return;

    if (_joined) {
      await leaveRoom();
    }

    await initialize();

    if (roomID.trim().isEmpty ||
        userID.trim().isEmpty ||
        userName.trim().isEmpty) {
      throw Exception('Room ID অথবা User ID খালি রাখা যাবে না।');
    }

    _roomID = roomID;
    _localUserID = userID;
    _localStreamID = 'fl_${roomID}_${userID}';

    _remoteStreams.clear();

    ZegoExpressEngine.onRoomStreamUpdate =
        (room, updateType, streamList, extendedData) {
      if (room != _roomID) return;

      if (updateType == ZegoUpdateType.Add) {
        for (final stream in streamList) {
          if (stream.streamID == _localStreamID) continue;

          if (_remoteStreams.add(stream.streamID)) {
            unawaited(
              ZegoExpressEngine.instance.startPlayingStream(
                stream.streamID,
              ),
            );
          }
        }
      } else {
        for (final stream in streamList) {
          if (_remoteStreams.remove(stream.streamID)) {
            unawaited(
              ZegoExpressEngine.instance.stopPlayingStream(
                stream.streamID,
              ),
            );
          }
        }
      }
    };

    final config = ZegoRoomConfig.defaultConfig()
      ..isUserStatusNotify = true;

    final result =
        await ZegoExpressEngine.instance.loginRoom(
      roomID,
      ZegoUser(userID, userName),
      config: config,
    );

    if (result.errorCode != 0) {
      _roomID = null;
      _localUserID = null;
      _localStreamID = null;

      throw Exception(
        'ZEGOCLOUD Room Login Failed: ${result.errorCode}',
      );
    }

    _joined = true;

    if (publishImmediately) {
      await startTalking();
    }

    debugPrint('Joined Zego room: $roomID');
  }

  Future<void> startTalking() async {
    if (!_joined || _localStreamID == null) {
      throw Exception('আগে রুমে প্রবেশ করুন।');
    }

    if (_publishing) return;

    await ZegoExpressEngine.instance.startPublishingStream(
      _localStreamID!,
    );

    _publishing = true;

    await ZegoExpressEngine.instance.mutePublishStreamAudio(
      false,
    );

    debugPrint('Microphone publishing started.');
  }

  Future<void> stopTalking() async {
    if (!_publishing) return;

    await ZegoExpressEngine.instance.mutePublishStreamAudio(
      true,
    );

    await ZegoExpressEngine.instance.stopPublishingStream();

    _publishing = false;

    debugPrint('Microphone publishing stopped.');
  }

  Future<void> setMicrophoneMuted(bool muted) async {
    if (!_publishing) return;

    await ZegoExpressEngine.instance.mutePublishStreamAudio(
      muted,
    );
  }

  Future<void> leaveRoom() async {
    if (!_joined || _roomID == null) return;

    final room = _roomID!;

    if (_publishing) {
      await stopTalking();
    }

    for (final streamID in _remoteStreams.toList()) {
      await ZegoExpressEngine.instance.stopPlayingStream(
        streamID,
      );
    }

    _remoteStreams.clear();

    ZegoExpressEngine.onRoomStreamUpdate = null;

    await ZegoExpressEngine.instance.logoutRoom(room);

    _joined = false;
    _publishing = false;
    _roomID = null;
    _localUserID = null;
    _localStreamID = null;

    debugPrint('Left Zego room: $room');
  }
}
