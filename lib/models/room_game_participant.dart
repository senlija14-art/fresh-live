
class RoomGameParticipant {
  final String id;
  final String gameId;
  final String userId;
  final String userName;
  final String? userPhoto;
  final int score;
  final int rank;
  final bool isWinner;
  final DateTime joinedAt;

  const RoomGameParticipant({
    required this.id,
    required this.gameId,
    required this.userId,
    required this.userName,
    this.userPhoto,
    this.score = 0,
    this.rank = 0,
    this.isWinner = false,
    required this.joinedAt,
  });

  factory RoomGameParticipant.fromMap(Map<String, dynamic> map) {
    return RoomGameParticipant(
      id: map['id']?.toString() ?? '',
      gameId: map['game_id']?.toString() ?? '',
      userId: map['user_id']?.toString() ?? '',
      userName: map['user_name']?.toString() ?? '',
      userPhoto: map['user_photo']?.toString(),
      score: (map['score'] as num?)?.toInt() ?? 0,
      rank: (map['rank'] as num?)?.toInt() ?? 0,
      isWinner: map['is_winner'] as bool? ?? false,
      joinedAt: DateTime.tryParse(
            map['joined_at']?.toString() ?? '',
          ) ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'game_id': gameId,
      'user_id': userId,
      'user_name': userName,
      'user_photo': userPhoto,
      'score': score,
      'rank': rank,
      'is_winner': isWinner,
      'joined_at': joinedAt.toIso8601String(),
    };
  }
}
