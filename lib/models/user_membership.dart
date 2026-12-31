
import 'membership_plan.dart';

class UserMembership {
  final String id;
  final String userId;
  final String planId;
  final MembershipType type;
  final DateTime startedAt;
  final DateTime expiresAt;
  final bool isActive;

  const UserMembership({
    required this.id,
    required this.userId,
    required this.planId,
    required this.type,
    required this.startedAt,
    required this.expiresAt,
    required this.isActive,
  });

  bool get isExpired =>
      !expiresAt.isAfter(DateTime.now());

  bool get isCurrentlyActive =>
      isActive && !isExpired;

  factory UserMembership.fromMap(
    Map<String, dynamic> map,
  ) {
    return UserMembership(
      id: (map['id'] ?? '').toString(),
      userId: (map['user_id'] ?? '').toString(),
      planId: (map['plan_id'] ?? '').toString(),
      type: map['type'] == 'svip'
          ? MembershipType.svip
          : MembershipType.vip,
      startedAt: DateTime.parse(
        map['started_at'].toString(),
      ),
      expiresAt: DateTime.parse(
        map['expires_at'].toString(),
      ),
      isActive: map['is_active'] == true,
    );
  }
}
