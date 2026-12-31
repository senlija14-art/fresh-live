
class Moment {
  final String id;
  final String userId;
  final String userName;
  final String? userPhoto;
  final String? imageUrl;
  final String? caption;
  final DateTime createdAt;
  final int likeCount;
  final int commentCount;
  final bool isLiked;

  const Moment({
    required this.id,
    required this.userId,
    required this.userName,
    this.userPhoto,
    this.imageUrl,
    this.caption,
    required this.createdAt,
    this.likeCount = 0,
    this.commentCount = 0,
    this.isLiked = false,
  });

  factory Moment.fromMap(Map<String, dynamic> map) {
    return Moment(
      id: (map['id'] ?? '').toString(),
      userId: (map['user_id'] ?? '').toString(),
      userName: (map['user_name'] ?? '').toString(),
      userPhoto: map['user_photo']?.toString(),
      imageUrl: map['image_url']?.toString(),
      caption: map['caption']?.toString(),
      createdAt: DateTime.tryParse(
            (map['created_at'] ?? '').toString(),
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0),
      likeCount: (map['like_count'] as num?)?.toInt() ?? 0,
      commentCount:
          (map['comment_count'] as num?)?.toInt() ?? 0,
      isLiked: map['is_liked'] == true,
    );
  }
}
