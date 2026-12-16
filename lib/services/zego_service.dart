
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:zego_express_engine/zego_express_engine.dart';

class ZegoService {
  ZegoService._();

  static final ZegoService instance = ZegoService._();

  static const int appID = 2141705394;
  static const String appSign =
      String.fromEnvironment('ZEGO_APP_SIGN');

  final ValueNotifier<Set<String>> activeStreamIds =
      ValueNotifier<Set<String>>({});

  final ValueNotifier<Set<String>> speakingStreamIds =
      ValueNotifier<Set<String>>({});

  final ValueNotifier<Set<String>> speakingUserIds =
      ValueNotifier<Set<String>>({});

  bool _engineCreated = false;
  bool _joined = false;
  bool _publishing = false;
  bool _localSpeaking = false;
  bool _roomForcedMuted = false;
  bool _speakerOn = true;

  String? _roomID;
  String? _localStreamID;
  String? _localUserID;

  final Set<String> _remoteStreams = {};
  final Set<String> _remoteSpeaking = {};
  final Map<String, String> _streamUsers = {};

  bool get isJoined => _joined;
  bool get isPublishing => _publishing;
  bool get isRoomForcedMuted => _roomForcedMuted;
  bool get isSpeakerOn => _speakerOn;

  void _updateSpeaking() {
    final streams = <String>{};

    if (_localSpeaking && _localStreamID != null) {
      streams.add(_localStreamID!);
    }

    streams.addAll(_remoteSpeaking);
    speakingStreamIds.value = streams;

    final users = <String>{};

    if (_localSpeaking && _localUserID != null) {
      users.add(_localUserID!);
    }

    for (final streamID in _remoteSpeaking) {
      final userID = _streamUsers[streamID];
      if (userID != null) {
        users.add(userID);
      }
    }

    speakingUserIds.value = users;
  }

  void _updateActiveStreams() {
    activeStreamIds.value = {
      ..._remoteStreams,
      if (_publishing && _localStreamID != null)
        _localStreamID!,
    };
  }

  Future<void> initialize() async {
    if (_engineCreated) return;

    if (appSign.isEmpty) {
      throw Exception('ZEGO_APP_SIGN পাওয়া যায়নি।');
    }

    await ZegoExpressEngine.createEngineWithProfile(
      ZegoEngineProfile(
        appID,
        ZegoScenario.StandardVoiceCall,
        appSign: appSign,
      ),
    );

    await ZegoExpressEngine.instance.enableCamera(false);

    await ZegoExpressEngine.instance
        .muteAllPlayStreamAudio(_roomForcedMuted);

    await ZegoExpressEngine.instance
        .setAudioRouteToSpeaker(_speakerOn);

    ZegoExpressEngine.onCapturedSoundLevelUpdate =
        (double level) {
      _localSpeaking =
          _publishing && !_roomForcedMuted && level >= 8.0;
      _updateSpeaking();
    };

    ZegoExpressEngine.onRemoteSoundLevelUpdate =
        (Map<String, double> levels) {
      _remoteSpeaking
        ..clear()
        ..addAll(
          levels.entries
              .where((entry) => entry.value >= 8.0)
              .map((entry) => entry.key),
        );

      _updateSpeaking();
    };

    await ZegoExpressEngine.instance.startSoundLevelMonitor();

    _engineCreated = true;
  }

  Future<void> setSpeakerOn(bool enabled) async {
    _speakerOn = enabled;

    if (!_engineCreated) return;

    await ZegoExpressEngine.instance
        .setAudioRouteToSpeaker(enabled);
  }

  Future<void> toggleSpeaker() async {
    await setSpeakerOn(!_speakerOn);
  }

  Future<void> setRoomForcedMuted(bool muted) async {
    _roomForcedMuted = muted;

    if (!_engineCreated) return;

    await ZegoExpressEngine.instance
        .muteAllPlayStreamAudio(muted);

    if (_publishing) {
      await ZegoExpressEngine.instance
          .mutePublishStreamAudio(muted);

      if (muted) {
        _localSpeaking = false;
        _updateSpeaking();
      }
    }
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

    if (roomID.trim().isEmpty ||
        userID.trim().isEmpty ||
        userName.trim().isEmpty) {
      throw Exception('Room ID অথবা User ID খালি।');
    }

    await initialize();

    _roomID = roomID;
    _localUserID = userID;
    _localStreamID = 'fl_${roomID}_$userID';

    _remoteStreams.clear();
    _remoteSpeaking.clear();
    _streamUsers.clear();
    _localSpeaking = false;

    _updateActiveStreams();
    _updateSpeaking();

    ZegoExpressEngine.onRoomStreamUpdate =
        (room, updateType, streamList, extendedData) {
      if (room != _roomID) return;

      if (updateType == ZegoUpdateType.Add) {
        for (final stream in streamList) {
          if (stream.streamID == _localStreamID) continue;

          _streamUsers[stream.streamID] =
              stream.user.userID;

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
          _remoteStreams.remove(stream.streamID);
          _remoteSpeaking.remove(stream.streamID);
          _streamUsers.remove(stream.streamID);

          unawaited(
            ZegoExpressEngine.instance.stopPlayingStream(
              stream.streamID,
            ),
          );
        }
      }

      _updateActiveStreams();
      _updateSpeaking();
    };

    final config = ZegoRoomConfig.defaultConfig()
      ..isUserStatusNotify = true;

    final result = await ZegoExpressEngine.instance.loginRoom(
      roomID,
      ZegoUser(userID, userName),
      config: config,
    );

    if (result.errorCode != 0) {
      _roomID = null;
      _localStreamID = null;
      _localUserID = null;

      throw Exception(
        'Room login failed: ${result.errorCode}',
      );
    }

    _joined = true;

    if (publishImmediately) {
      await startTalking();
    }
  }

  Future<void> startTalking() async {
    if (!_joined || _localStreamID == null) {
      throw Exception('আগে রুমে প্রবেশ করুন।');
    }

    if (_publishing) return;

    await ZegoExpressEngine.instance.startPublishingStream(
      _localStreamID!,
    );

    await ZegoExpressEngine.instance
        .mutePublishStreamAudio(_roomForcedMuted);

    _publishing = true;
    _localSpeaking = false;

    _updateActiveStreams();
    _updateSpeaking();
  }

  Future<void> stopTalking() async {
    if (!_publishing) return;

    await ZegoExpressEngine.instance
        .mutePublishStreamAudio(true);

    await ZegoExpressEngine.instance.stopPublishingStream();

    _publishing = false;
    _localSpeaking = false;

    _updateActiveStreams();
    _updateSpeaking();
  }

  Future<void> setMicrophoneMuted(bool muted) async {
    if (!_publishing) return;

    final finalMuted = muted || _roomForcedMuted;

    await ZegoExpressEngine.instance
        .mutePublishStreamAudio(finalMuted);

    if (finalMuted) {
      _localSpeaking = false;
      _updateSpeaking();
    }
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
    _remoteSpeaking.clear();
    _streamUsers.clear();
    _localSpeaking = false;

    ZegoExpressEngine.onRoomStreamUpdate = null;

    _updateActiveStreams();
    _updateSpeaking();

    await ZegoExpressEngine.instance.logoutRoom(room);

    _joined = false;
    _publishing = false;
    _roomID = null;
    _localStreamID = null;
    _localUserID = null;
  }
}
