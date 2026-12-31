
class RoomFrame {
  final String id;
  final String name;
  final String imageUrl;
  final String category;
  final int coinPrice;
  final bool isPremium;
  final bool isActive;
  final DateTime? expiresAt;

  const RoomFrame({
    required this.id,
    required this.name,
    required this.imageUrl,
    this.category = 'standard',
    this.coinPrice = 0,
    this.isPremium = false,
    this.isActive = true,
    this.expiresAt,
  });

  bool get isExpired {
    return expiresAt != null &&
        DateTime.now().isAfter(expiresAt!);
  }

  factory RoomFrame.fromMap(Map<String, dynamic> map) {
    return RoomFrame(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      imageUrl: map['image_url']?.toString() ?? '',
      category: map['category']?.toString() ?? 'standard',
      coinPrice: (map['coin_price'] as num?)?.toInt() ?? 0,
      isPremium: map['is_premium'] as bool? ?? false,
      isActive: map['is_active'] as bool? ?? true,
      expiresAt: map['expires_at'] == null
          ? null
          : DateTime.tryParse(map['expires_at'].toString()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'image_url': imageUrl,
      'category': category,
      'coin_price': coinPrice,
      'is_premium': isPremium,
      'is_active': isActive,
      'expires_at': expiresAt?.toIso8601String(),
    };
  }
}
