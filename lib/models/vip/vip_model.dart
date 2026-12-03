class VipModel {
  final String id;
  final String name;
  final int level;
  final int requiredCoins;
  final String frameUrl;
  final String badgeUrl;
  final bool isActive;

  const VipModel({
    required this.id,
    required this.name,
    this.level = 1, 
    this.requiredCoins = 0,
    this.frameUrl = '',
    this.badgeUrl = '',
    this.isActive = true,
  });

  factory VipModel.fromJson(Map<String, dynamic> json) {
    return VipModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'VIP',
      level: int.tryParse(json['level']?.toString() ?? '') ?? 1,
      requiredCoins:
          int.tryParse(json['required_coins']?.toString() ?? '') ?? 0,
      frameUrl: json['frame_url']?.toString() ?? '',
      badgeUrl: json['badge_url']?.toString() ?? '',
      isActive: json['is_active'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'level': level,
      'required_coins': requiredCoins,
      'frame_url': frameUrl,
      'badge_url': badgeUrl,
      'is_active': isActive,
    };
  }
}
