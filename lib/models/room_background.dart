
class RoomBackground {
  final String id;
  final String name;
  final String imageUrl;
  final String category;
  final bool isDefault;
  final bool isPremium;
  final int coinPrice;
  final bool isActive;

  const RoomBackground({
    required this.id,
    required this.name,
    required this.imageUrl,
    this.category = 'standard',
    this.isDefault = false,
    this.isPremium = false,
    this.coinPrice = 0,
    this.isActive = true,
  });

  factory RoomBackground.fromMap(Map<String, dynamic> map) {
    return RoomBackground(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      imageUrl: map['image_url']?.toString() ?? '',
      category: map['category']?.toString() ?? 'standard',
      isDefault: map['is_default'] as bool? ?? false,
      isPremium: map['is_premium'] as bool? ?? false,
      coinPrice: (map['coin_price'] as num?)?.toInt() ?? 0,
      isActive: map['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'image_url': imageUrl,
      'category': category,
      'is_default': isDefault,
      'is_premium': isPremium,
      'coin_price': coinPrice,
      'is_active': isActive,
    };
  }
}
