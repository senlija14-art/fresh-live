class GiftModel {
  final String id;
  final String name;
  final String imageUrl;
  final String animationUrl;
  final int coinPrice;
  final String category;

  const GiftModel({
    required this.id,
    required this.name,
    this.imageUrl = '',
    this.animationUrl = '',
    this.coinPrice = 0,
    this.category = 'Normal',
  });

  factory GiftModel.fromJson(Map<String, dynamic> json) {
    return GiftModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Gift',
      imageUrl: json['image_url']?.toString() ?? '',
      animationUrl: json['animation_url']?.toString() ?? '',
      coinPrice:
          int.tryParse(json['coin_price']?.toString() ?? '') ?? 0,
      category: json['category']?.toString() ?? 'Normal',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'image_url': imageUrl,
      'animation_url': animationUrl,
      'coin_price': coinPrice,
      'category': category,
    };
  }
}
