class FriendModel {
  final String id;
  final String userId;
  final String friendId;
  final String friendName;
  final String friendPhoto;
  final String status;
  final DateTime createdAt;

  const FriendModel({
    required this.id,
    required this.userId,
    required this.friendId,
    this.friendName = 'User',
    this.friendPhoto = '',
    this.status = 'pending',
    required this.createdAt,
  });

  factory FriendModel.fromJson(Map<String, dynamic> json) {
    return FriendModel(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      friendId: json['friend_id']?.toString() ?? '',
      friendName: json['friend_name']?.toString() ?? 'User',
      friendPhoto: json['friend_photo']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
      createdAt: DateTime.tryParse(
            json['created_at']?.toString() ?? '',
          ) ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'friend_id': friendId,
      'friend_name': friendName,
      'friend_photo': friendPhoto,
      'status': status,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
