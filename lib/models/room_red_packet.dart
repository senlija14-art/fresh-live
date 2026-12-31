
class RoomRedPacket {
  final String id;
  final String roomId;
  final String senderId;
  final int totalCoins;
  final int packetCount;
  final int remainingCoins;
  final int remainingPackets;
  final String status;
  final DateTime createdAt;
  final DateTime? expiresAt;

  const RoomRedPacket({
    required this.id,
    required this.roomId,
    required this.senderId,
    required this.totalCoins,
    required this.packetCount,
    required this.remainingCoins,
    required this.remainingPackets,
    this.status = 'active',
    required this.createdAt,
    this.expiresAt,
  });

  bool get isActive => status == 'active';

  bool get isFinished => status == 'finished';

  bool get isExpired {
    return expiresAt != null &&
        DateTime.now().isAfter(expiresAt!);
  }

  factory RoomRedPacket.fromMap(Map<String, dynamic> map) {
    return RoomRedPacket(
      id: map['id']?.toString() ?? '',
      roomId: map['room_id']?.toString() ?? '',
      senderId: map['sender_id']?.toString() ?? '',
      totalCoins: (map['total_coins'] as num?)?.toInt() ?? 0,
      packetCount: (map['packet_count'] as num?)?.toInt() ?? 0,
      remainingCoins:
          (map['remaining_coins'] as num?)?.toInt() ?? 0,
      remainingPackets:
          (map['remaining_packets'] as num?)?.toInt() ?? 0,
      status: map['status']?.toString() ?? 'active',
      createdAt: DateTime.tryParse(
            map['created_at']?.toString() ?? '',
          ) ??
          DateTime.now(),
      expiresAt: map['expires_at'] == null
          ? null
          : DateTime.tryParse(map['expires_at'].toString()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'room_id': roomId,
      'sender_id': senderId,
      'total_coins': totalCoins,
      'packet_count': packetCount,
      'remaining_coins': remainingCoins,
      'remaining_packets': remainingPackets,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'expires_at': expiresAt?.toIso8601String(),
    };
  }
}
