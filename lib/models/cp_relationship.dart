
class CpRelationship {
  final String id;
  final String userOneId;
  final String userTwoId;
  final int lovePoints;
  final int level;
  final String status;
  final DateTime createdAt;

  const CpRelationship({
    required this.id,
    required this.userOneId,
    required this.userTwoId,
    this.lovePoints = 0,
    this.level = 0,
    this.status = 'pending',
    required this.createdAt,
  });

  factory CpRelationship.fromMap(
    Map<String, dynamic> map,
  ) {
    return CpRelationship(
      id: (map['id'] ?? '').toString(),
      userOneId: (map['user_one_id'] ?? '').toString(),
      userTwoId: (map['user_two_id'] ?? '').toString(),
      lovePoints:
          (map['love_points'] as num?)?.toInt() ?? 0,
      level: (map['level'] as num?)?.toInt() ?? 0,
      status: (map['status'] ?? 'pending').toString(),
      createdAt: DateTime.tryParse(
            (map['created_at'] ?? '').toString(),
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}
