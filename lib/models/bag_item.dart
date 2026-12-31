
class BagItem {
  final String id;
  final String name;
  final String category;
  final String? imageUrl;
  final bool isOwned;
  final bool isActive;
  final DateTime? expiresAt;

  const BagItem({
    required this.id,
    required this.name,
    required this.category,
    this.imageUrl,
    required this.isOwned,
    required this.isActive,
    this.expiresAt,
  });

  factory BagItem.fromMap(Map<String, dynamic> map) {
    return BagItem(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      category: (map['category'] ?? '').toString(),
      imageUrl: map['image_url']?.toString(),
      isOwned: map['is_owned'] == true,
      isActive: map['is_active'] == true,
      expiresAt: map['expires_at'] == null
          ? null
          : DateTime.tryParse(
              map['expires_at'].toString(),
            ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'image_url': imageUrl,
      'is_owned': isOwned,
      'is_active': isActive,
      'expires_at': expiresAt?.toIso8601String(),
    };
  }
}
