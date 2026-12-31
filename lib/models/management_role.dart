
enum ManagementRole {
  appsOwner,
  countryManager,
  manager,
  admin,
  superAdmin,
  bd,
  agency,
  hosting,
}

extension ManagementRoleInfo on ManagementRole {
  String get title {
    switch (this) {
      case ManagementRole.appsOwner:
        return 'Apps Owner';
      case ManagementRole.countryManager:
        return 'Country Manager';
      case ManagementRole.manager:
        return 'Manager';
      case ManagementRole.admin:
        return 'Admin';
      case ManagementRole.superAdmin:
        return 'Super Admin';
      case ManagementRole.bd:
        return 'BD';
      case ManagementRole.agency:
        return 'Agency';
      case ManagementRole.hosting:
        return 'Hosting';
    }
  }

  int get priority {
    switch (this) {
      case ManagementRole.appsOwner:
        return 0;
      case ManagementRole.countryManager:
        return 1;
      case ManagementRole.manager:
        return 2;
      case ManagementRole.admin:
        return 3;
      case ManagementRole.superAdmin:
        return 4;
      case ManagementRole.bd:
        return 5;
      case ManagementRole.agency:
        return 6;
      case ManagementRole.hosting:
        return 7;
    }
  }

  bool canManage(ManagementRole other) {
    return priority < other.priority;
  }
}

class UserManagementRole {
  final String id;
  final String userId;
  final ManagementRole role;
  final String? countryCode;
  final String? assignedBy;
  final DateTime assignedAt;
  final bool isActive;

  const UserManagementRole({
    required this.id,
    required this.userId,
    required this.role,
    this.countryCode,
    this.assignedBy,
    required this.assignedAt,
    this.isActive = true,
  });

  factory UserManagementRole.fromMap(
    Map<String, dynamic> map,
  ) {
    final roleName = (map['role'] ?? 'hosting').toString();

    final role = ManagementRole.values.firstWhere(
      (item) => item.name == roleName,
      orElse: () => ManagementRole.hosting,
    );

    return UserManagementRole(
      id: (map['id'] ?? '').toString(),
      userId: (map['user_id'] ?? '').toString(),
      role: role,
      countryCode: map['country_code']?.toString(),
      assignedBy: map['assigned_by']?.toString(),
      assignedAt: DateTime.tryParse(
            (map['assigned_at'] ?? '').toString(),
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      isActive: map['is_active'] != false,
    );
  }
}
