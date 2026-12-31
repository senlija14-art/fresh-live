
class RoomReport {
  final String id;
  final String roomId;
  final String reporterId;
  final String reportedUserId;
  final String reason;
  final String? description;
  final String status;
  final DateTime createdAt;

  const RoomReport({
    required this.id,
    required this.roomId,
    required this.reporterId,
    required this.reportedUserId,
    required this.reason,
    this.description,
    this.status = 'pending',
    required this.createdAt,
  });

  factory RoomReport.fromMap(
    Map<String, dynamic> map,
  ) {
    return RoomReport(
      id: (map['id'] ?? '').toString(),
      roomId: (map['room_id'] ?? '').toString(),
      reporterId: (map['reporter_id'] ?? '').toString(),
      reportedUserId:
          (map['reported_user_id'] ?? '').toString(),
      reason: (map['reason'] ?? '').toString(),
      description: map['description']?.toString(),
      status: (map['status'] ?? 'pending').toString(),
      createdAt: DateTime.tryParse(
            (map['created_at'] ?? '').toString(),
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}
