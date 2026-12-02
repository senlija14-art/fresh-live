

class UserModel {
  final String id;
  final String name;
  final String photoUrl;
  final String country;
  final int level;
  final int coins;
  final String vipLevel;
  final bool isOnline;

  const UserModel({
    required this.id,
    required this.name,
    this.photoUrl = '',
    this.country = 'Bangladesh',
    this.level = 1,
    this.coins = 0,
    this.vipLevel = 'Normal',
    this.isOnline = false,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'User',
      photoUrl: json['photo_url']?.toString() ?? '',
      country: json['country']?.toString() ?? 'Bangladesh',
      level: int.tryParse(json['level']?.toString() ?? '') ?? 1,
      coins: int.tryParse(json['coins']?.toString() ?? '') ?? 0,
      vipLevel: json['vip_level']?.toString() ?? 'Normal',
      isOnline: json['is_online'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'photo_url': photoUrl,
      'country': country,
      'level': level,
      'coins': coins,
      'vip_level': vipLevel,
      'is_online': isOnline,
    };
  }
}
