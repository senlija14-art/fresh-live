
class RoomEntryRequest {
  final String id;
  final String roomId;
  final String userId;
  final String userName;
  final String? userPhoto;
  final int seatIndex;
  final String status;
  final DateTime createdAt;
  final DateTime? respondedAt;

  const RoomEntryRequest({
    required this.id,
    required this.roomId,
    required this.userId,
    required this.userName,
    this.userPhoto,
    required this.seatIndex,
    this.status = 'pending',
    required this.createdAt,
    this.respondedAt,
  });

  bool get isPending => status == 'pending';

  bool get isApproved => status == 'approved';

  bool get isRejected => status == 'rejected';

  factory RoomEntryRequest.fromMap(Map<String, dynamic> map) {
    return RoomEntryRequest(
      id: map['id']?.toString() ?? '',
      roomId: map['room_id']?.toString() ?? '',
      userId: map['user_id']?.toString() ?? '',
      userName: map['user_name']?.toString() ?? '',
      userPhoto: map['user_photo']?.toString(),
      seatIndex: (map['seat_index'] as num?)?.toInt() ?? 0,
      status: map['status']?.toString() ?? 'pending',
      createdAt: DateTime.tryParse(
            map['created_at']?.toString() ?? '',
          ) ??
          DateTime.now(),
      respondedAt: map['responded_at'] == null
          ? null
          : DateTime.tryParse(map['responded_at'].toString()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'room_id': roomId,
      'user_id': userId,
      'user_name': userName,
      'user_photo': userPhoto,
      'seat_index': seatIndex,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'responded_at': respondedAt?.toIso8601String(),
    };
  }
}
