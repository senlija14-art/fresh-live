
class RoomTheme {
  final String id;
  final String name;
  final String category;
  final int primaryColor;
  final int secondaryColor;
  final int backgroundColor;
  final String? backgroundImageUrl;
  final bool isPremium;
  final int coinPrice;
  final bool isActive;

  const RoomTheme({
    required this.id,
    required this.name,
    this.category = 'standard',
    required this.primaryColor,
    required this.secondaryColor,
    required this.backgroundColor,
    this.backgroundImageUrl,
    this.isPremium = false,
    this.coinPrice = 0,
    this.isActive = true,
  });

  factory RoomTheme.fromMap(Map<String, dynamic> map) {
    return RoomTheme(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      category: map['category']?.toString() ?? 'standard',
      primaryColor:
          (map['primary_color'] as num?)?.toInt() ?? 0,
      secondaryColor:
          (map['secondary_color'] as num?)?.toInt() ?? 0,
      backgroundColor:
          (map['background_color'] as num?)?.toInt() ?? 0,
      backgroundImageUrl: map['background_image_url']?.toString(),
      isPremium: map['is_premium'] as bool? ?? false,
      coinPrice: (map['coin_price'] as num?)?.toInt() ?? 0,
      isActive: map['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'primary_color': primaryColor,
      'secondary_color': secondaryColor,
      'background_color': backgroundColor,
      'background_image_url': backgroundImageUrl,
      'is_premium': isPremium,
      'coin_price': coinPrice,
      'is_active': isActive,
    };
  }
}
