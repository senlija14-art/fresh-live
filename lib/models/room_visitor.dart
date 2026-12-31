
class RoomVisitor {
  final String id;
  final String roomId;
  final String userId;
  final String userName;
  final String? userPhoto;
  final DateTime enteredAt;
  final DateTime? leftAt;

  const RoomVisitor({
    required this.id,
    required this.roomId,
    required this.userId,
    required this.userName,
    this.userPhoto,
    required this.enteredAt,
    this.leftAt,
  });

  bool get isInside => leftAt == null;

  Duration get visitDuration {
    return (leftAt ?? DateTime.now()).difference(enteredAt);
  }

  factory RoomVisitor.fromMap(Map<String, dynamic> map) {
    return RoomVisitor(
      id: map['id']?.toString() ?? '',
      roomId: map['room_id']?.toString() ?? '',
      userId: map['user_id']?.toString() ?? '',
      userName: map['user_name']?.toString() ?? '',
      userPhoto: map['user_photo']?.toString(),
      enteredAt: DateTime.tryParse(
            map['entered_at']?.toString() ?? '',
          ) ??
          DateTime.now(),
      leftAt: map['left_at'] == null
          ? null
          : DateTime.tryParse(map['left_at'].toString()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'room_id': roomId,
      'user_id': userId,
      'user_name': userName,
      'user_photo': userPhoto,
      'entered_at': enteredAt.toIso8601String(),
      'left_at': leftAt?.toIso8601String(),
    };
  }
}
