
class FamilyMember {
  final String id;
  final String familyId;
  final String userId;
  final String role;
  final DateTime joinedAt;
  final bool isActive;

  const FamilyMember({
    required this.id,
    required this.familyId,
    required this.userId,
    required this.role,
    required this.joinedAt,
    this.isActive = true,
  });

  factory FamilyMember.fromMap(
    Map<String, dynamic> map,
  ) {
    return FamilyMember(
      id: (map['id'] ?? '').toString(),
      familyId: (map['family_id'] ?? '').toString(),
      userId: (map['user_id'] ?? '').toString(),
      role: (map['role'] ?? 'member').toString(),
      joinedAt: DateTime.tryParse(
            (map['joined_at'] ?? '').toString(),
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      isActive: map['is_active'] != false,
    );
  }
}
