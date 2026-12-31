
class RoomSeat {
  final String id;
  final String roomId;
  final int seatIndex;
  final String? userId;
  final String? userName;
  final String? userPhoto;
  final bool isMuted;
  final bool isLocked;

  const RoomSeat({
    required this.id,
    required this.roomId,
    required this.seatIndex,
    this.userId,
    this.userName,
    this.userPhoto,
    this.isMuted = false,
    this.isLocked = false,
  });

  bool get isOccupied =>
      userId != null && userId!.isNotEmpty;

  factory RoomSeat.fromMap(
    Map<String, dynamic> map,
  ) {
    return RoomSeat(
      id: (map['id'] ?? '').toString(),
      roomId: (map['room_id'] ?? '').toString(),
      seatIndex: (map['seat_index'] as num?)?.toInt() ?? 0,
      userId: map['user_id']?.toString(),
      userName: map['user_name']?.toString(),
      userPhoto: map['user_photo']?.toString(),
      isMuted: map['is_muted'] == true,
      isLocked: map['is_locked'] == true,
    );
  }
}
