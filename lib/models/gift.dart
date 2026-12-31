
class Gift {
  final String id;
  final String name;
  final String imageUrl;
  final int coinPrice;
  final String category;
  final String? animationUrl;
  final bool isActive;

  const Gift({
    required this.id,
    required this.name,
    required this.imageUrl,
    required this.coinPrice,
    required this.category,
    this.animationUrl,
    this.isActive = true,
  });

  factory Gift.fromMap(Map<String, dynamic> map) {
    return Gift(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      imageUrl: (map['image_url'] ?? '').toString(),
      coinPrice: (map['coin_price'] as num?)?.toInt() ?? 0,
      category: (map['category'] ?? 'normal').toString(),
      animationUrl: map['animation_url']?.toString(),
      isActive: map['is_active'] != false,
    );
  }
}
