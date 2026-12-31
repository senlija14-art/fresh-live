
enum RoomAdminRole {
  owner,
  admin,
  moderator,
}

class RoomAdmin {
  final String id;
  final String roomId;
  final String userId;
  final RoomAdminRole role;
  final String assignedBy;
  final DateTime assignedAt;
  final bool isActive;

  const RoomAdmin({
    required this.id,
    required this.roomId,
    required this.userId,
    required this.role,
    required this.assignedBy,
    required this.assignedAt,
    this.isActive = true,
  });

  String get roleName {
    switch (role) {
      case RoomAdminRole.owner:
        return 'Owner';
      case RoomAdminRole.admin:
        return 'Admin';
      case RoomAdminRole.moderator:
        return 'Moderator';
    }
  }

  factory RoomAdmin.fromMap(
    Map<String, dynamic> map,
  ) {
    final roleName = (map['role'] ?? 'moderator').toString();

    final role = RoomAdminRole.values.firstWhere(
      (item) => item.name == roleName,
      orElse: () => RoomAdminRole.moderator,
    );

    return RoomAdmin(
      id: (map['id'] ?? '').toString(),
      roomId: (map['room_id'] ?? '').toString(),
      userId: (map['user_id'] ?? '').toString(),
      role: role,
      assignedBy: (map['assigned_by'] ?? '').toString(),
      assignedAt: DateTime.tryParse(
            (map['assigned_at'] ?? '').toString(),
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      isActive: map['is_active'] != false,
    );
  }
}
