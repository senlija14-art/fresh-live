
class RoomSeat {
  final String roomId;
  final int seatIndex;
  final String? userId;
  final DateTime? updatedAt;

  const RoomSeat({
    required this.roomId,
    required this.seatIndex,
    this.userId,
    this.updatedAt,
  });

  bool get isOccupied =>
      userId != null && userId!.isNotEmpty;

  factory RoomSeat.fromMap(Map<String, dynamic> map) {
    return RoomSeat(
      roomId: (map['room_id'] ?? '').toString(),
      seatIndex: (map['seat_number'] as num?)?.toInt() ?? 0,
      userId: map['user_id']?.toString(),
      updatedAt: map['updated_at'] == null
          ? null
          : DateTime.tryParse(map['updated_at'].toString()),
    );
  }
}
