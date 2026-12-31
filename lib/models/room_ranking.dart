
class RoomRanking {
  final String roomId;
  final String roomName;
  final String? roomImage;
  final int sendingCoins;
  final int rank;
  final DateTime periodStart;
  final DateTime periodEnd;

  const RoomRanking({
    required this.roomId,
    required this.roomName,
    this.roomImage,
    required this.sendingCoins,
    required this.rank,
    required this.periodStart,
    required this.periodEnd,
  });

  bool get isTopOne => rank == 1;

  factory RoomRanking.fromMap(
    Map<String, dynamic> map,
  ) {
    return RoomRanking(
      roomId: (map['room_id'] ?? '').toString(),
      roomName: (map['room_name'] ?? '').toString(),
      roomImage: map['room_image']?.toString(),
      sendingCoins:
          (map['sending_coins'] as num?)?.toInt() ?? 0,
      rank: (map['rank'] as num?)?.toInt() ?? 0,
      periodStart: DateTime.tryParse(
            (map['period_start'] ?? '').toString(),
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      periodEnd: DateTime.tryParse(
            (map['period_end'] ?? '').toString(),
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}
