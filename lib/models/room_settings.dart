
class RoomSettings {
  final String roomId;
  final bool allowGuests;
  final bool allowGift;
  final bool allowChat;
  final bool allowSeatRequests;
  final bool showOnlineMembers;
  final bool slowMode;
  final int slowModeSeconds;
  final int maxMessageLength;

  const RoomSettings({
    required this.roomId,
    this.allowGuests = true,
    this.allowGift = true,
    this.allowChat = true,
    this.allowSeatRequests = true,
    this.showOnlineMembers = true,
    this.slowMode = false,
    this.slowModeSeconds = 5,
    this.maxMessageLength = 300,
  });

  RoomSettings copyWith({
    String? roomId,
    bool? allowGuests,
    bool? allowGift,
    bool? allowChat,
    bool? allowSeatRequests,
    bool? showOnlineMembers,
    bool? slowMode,
    int? slowModeSeconds,
    int? maxMessageLength,
  }) {
    return RoomSettings(
      roomId: roomId ?? this.roomId,
      allowGuests: allowGuests ?? this.allowGuests,
      allowGift: allowGift ?? this.allowGift,
      allowChat: allowChat ?? this.allowChat,
      allowSeatRequests: allowSeatRequests ?? this.allowSeatRequests,
      showOnlineMembers: showOnlineMembers ?? this.showOnlineMembers,
      slowMode: slowMode ?? this.slowMode,
      slowModeSeconds: slowModeSeconds ?? this.slowModeSeconds,
      maxMessageLength: maxMessageLength ?? this.maxMessageLength,
    );
  }

  factory RoomSettings.fromMap(Map<String, dynamic> map) {
    return RoomSettings(
      roomId: map['room_id']?.toString() ?? '',
      allowGuests: map['allow_guests'] as bool? ?? true,
      allowGift: map['allow_gift'] as bool? ?? true,
      allowChat: map['allow_chat'] as bool? ?? true,
      allowSeatRequests: map['allow_seat_requests'] as bool? ?? true,
      showOnlineMembers: map['show_online_members'] as bool? ?? true,
      slowMode: map['slow_mode'] as bool? ?? false,
      slowModeSeconds: (map['slow_mode_seconds'] as num?)?.toInt() ?? 5,
      maxMessageLength: (map['max_message_length'] as num?)?.toInt() ?? 300,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'room_id': roomId,
      'allow_guests': allowGuests,
      'allow_gift': allowGift,
      'allow_chat': allowChat,
      'allow_seat_requests': allowSeatRequests,
      'show_online_members': showOnlineMembers,
      'slow_mode': slowMode,
      'slow_mode_seconds': slowModeSeconds,
      'max_message_length': maxMessageLength,
    };
  }
}
