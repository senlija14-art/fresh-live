class VoiceService {
  bool _isConnected = false;
  bool _isMuted = false;

  bool get isConnected => _isConnected;
  bool get isMuted => _isMuted;

  Future<bool> connectToRoom({
    required String roomId,
  }) async {
    if (roomId.trim().isEmpty) {
      return false;
    }

    // আসল Voice SDK পরে যুক্ত করা হবে।
    _isConnected = true;
    _isMuted = false;

    return true;
  }

  Future<void> toggleMute() async {
    if (!_isConnected) return;

    _isMuted = !_isMuted;
  }

  Future<void> leaveRoom() async {
    _isConnected = false;
    _isMuted = false;
  }
}
