
class RoomRedPacketClaim {
  final String id;
  final String packetId;
  final String roomId;
  final String userId;
  final int claimedCoins;
  final DateTime claimedAt;

  const RoomRedPacketClaim({
    required this.id,
    required this.packetId,
    required this.roomId,
    required this.userId,
    required this.claimedCoins,
    required this.claimedAt,
  });

  factory RoomRedPacketClaim.fromMap(Map<String, dynamic> map) {
    return RoomRedPacketClaim(
      id: map['id']?.toString() ?? '',
      packetId: map['packet_id']?.toString() ?? '',
      roomId: map['room_id']?.toString() ?? '',
      userId: map['user_id']?.toString() ?? '',
      claimedCoins:
          (map['claimed_coins'] as num?)?.toInt() ?? 0,
      claimedAt: DateTime.tryParse(
            map['claimed_at']?.toString() ?? '',
          ) ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'packet_id': packetId,
      'room_id': roomId,
      'user_id': userId,
      'claimed_coins': claimedCoins,
      'claimed_at': claimedAt.toIso8601String(),
    };
  }
}
