
import 'package:flutter/foundation.dart';

class ZegoService {
  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;

  Future<bool> initialize() async {
    try {
      // Zego SDK initialization will be added next.
      _isInitialized = false;
      return false;
    } catch (e) {
      debugPrint('Zego initialization error: $e');
      return false;
    }
  }

  Future<void> leaveRoom() async {
    _isInitialized = false;
  }
}
