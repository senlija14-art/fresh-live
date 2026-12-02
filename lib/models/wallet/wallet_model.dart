class WalletModel {
  final String id;
  final String userId;
  final int coins;
  final int totalEarned;
  final int totalSpent;
  final DateTime updatedAt;

  const WalletModel({
    required this.id,
    required this.userId,
    this.coins = 0,
    this.totalEarned = 0,
    this.totalSpent = 0,
    required this.updatedAt,
  });

  factory WalletModel.fromJson(Map<String, dynamic> json) {
    return WalletModel(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString() ?? '',
      coins: int.tryParse(json['coins']?.toString() ?? '') ?? 0,
      totalEarned:
          int.tryParse(json['total_earned']?.toString() ?? '') ?? 0,
      totalSpent:
          int.tryParse(json['total_spent']?.toString() ?? '') ?? 0,
      updatedAt: DateTime.tryParse(
            json['updated_at']?.toString() ?? '',
          ) ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'coins': coins,
      'total_earned': totalEarned,
      'total_spent': totalSpent,
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}
