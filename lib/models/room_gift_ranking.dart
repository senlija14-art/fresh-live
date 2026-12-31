
class RoomGiftRanking {
  final String userId;
  final String userName;
  final String? userPhoto;
  final int totalGiftCoins;
  final int giftCount;
  final int rank;

  const RoomGiftRanking({
    required this.userId,
    required this.userName,
    this.userPhoto,
    this.totalGiftCoins = 0,
    this.giftCount = 0,
    this.rank = 0,
  });

  factory RoomGiftRanking.fromMap(Map<String, dynamic> map) {
    return RoomGiftRanking(
      userId: map['user_id']?.toString() ?? '',
      userName: map['user_name']?.toString() ?? '',
      userPhoto: map['user_photo']?.toString(),
      totalGiftCoins:
          (map['total_gift_coins'] as num?)?.toInt() ?? 0,
      giftCount: (map['gift_count'] as num?)?.toInt() ?? 0,
      rank: (map['rank'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'user_name': userName,
      'user_photo': userPhoto,
      'total_gift_coins': totalGiftCoins,
      'gift_count': giftCount,
      'rank': rank,
    };
  }
}
