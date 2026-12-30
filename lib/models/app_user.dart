import 'package:flutter/foundation.dart';

@immutable
class AppUser {
  const AppUser({
    required this.id,
    required this.displayName,
    required this.publicId,
    required this.level,
    required this.coinBalance,
    this.photoUrl,
    this.coverPhotoUrl,
    this.sendingLevel = 0,
    this.receivingLevel = 0,
    this.selectedFrame,
  });

  final String id;
  final String displayName;
  final String publicId;
  final int level;
  final int coinBalance;
  final String? photoUrl;
  final String? coverPhotoUrl;
  final int sendingLevel;
  final int receivingLevel;
  final String? selectedFrame;

  factory AppUser.fromMap(Map<String, dynamic> map) {
    return AppUser(
      id: _stringValue(map['id']),
      displayName: _stringValue(
        map['display_name'] ?? map['name'],
        fallback: 'Fresh Live User',
      ),
      publicId: _stringValue(
        map['public_id'] ?? map['user_public_id'],
      ),
      level: _intValue(map['level']),
      coinBalance: _intValue(map['coin_balance']),
      photoUrl: _nullableString(map['photo_url']),
      coverPhotoUrl: _nullableString(map['cover_photo_url']),
      sendingLevel: _intValue(map['sending_level']),
      receivingLevel: _intValue(map['receiving_level']),
      selectedFrame: _nullableString(map['selected_frame']),
    );
  }

  Map<String, dynamic> toProfileUpdateMap() {
    return {
      'display_name': displayName,
      'photo_url': photoUrl,
      'cover_photo_url': coverPhotoUrl,
      'selected_frame': selectedFrame,
    };
  }

  AppUser copyWith({
    String? displayName,
    String? publicId,
    int? level,
    int? coinBalance,
    String? photoUrl,
    String? coverPhotoUrl,
    int? sendingLevel,
    int? receivingLevel,
    String? selectedFrame,
  }) {
    return AppUser(
      id: id,
      displayName: displayName ?? this.displayName,
      publicId: publicId ?? this.publicId,
      level: level ?? this.level,
      coinBalance: coinBalance ?? this.coinBalance,
      photoUrl: photoUrl ?? this.photoUrl,
      coverPhotoUrl: coverPhotoUrl ?? this.coverPhotoUrl,
      sendingLevel: sendingLevel ?? this.sendingLevel,
      receivingLevel: receivingLevel ?? this.receivingLevel,
      selectedFrame: selectedFrame ?? this.selectedFrame,
    );
  }

  static String _stringValue(dynamic value, {String fallback = ''}) {
    if (value == null) return fallback;
    final result = value.toString().trim();
    return result.isEmpty ? fallback : result;
  }

  static String? _nullableString(dynamic value) {
    if (value == null) return null;
    final result = value.toString().trim();
    return result.isEmpty ? null : result;
  }

  static int _intValue(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
