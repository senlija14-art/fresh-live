
class MomentComment {
  final String id;
  final String momentId;
  final String userId;
  final String userName;
  final String? userPhoto;
  final String content;
  final DateTime createdAt;

  const MomentComment({
    required this.id,
    required this.momentId,
    required this.userId,
    required this.userName,
    this.userPhoto,
    required this.content,
    required this.createdAt,
  });

  factory MomentComment.fromMap(
    Map<String, dynamic> map,
  ) {
    return MomentComment(
      id: (map['id'] ?? '').toString(),
      momentId: (map['moment_id'] ?? '').toString(),
      userId: (map['user_id'] ?? '').toString(),
      userName: (map['user_name'] ?? '').toString(),
      userPhoto: map['user_photo']?.toString(),
      content: (map['content'] ?? '').toString(),
      createdAt: DateTime.tryParse(
            (map['created_at'] ?? '').toString(),
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}
