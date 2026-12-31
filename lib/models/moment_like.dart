
class MomentLike {
  final String id;
  final String momentId;
  final String userId;
  final DateTime createdAt;

  const MomentLike({
    required this.id,
    required this.momentId,
    required this.userId,
    required this.createdAt,
  });

  factory MomentLike.fromMap(
    Map<String, dynamic> map,
  ) {
    return MomentLike(
      id: (map['id'] ?? '').toString(),
      momentId: (map['moment_id'] ?? '').toString(),
      userId: (map['user_id'] ?? '').toString(),
      createdAt: DateTime.tryParse(
            (map['created_at'] ?? '').toString(),
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}
