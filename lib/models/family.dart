
class Family {
  final String id;
  final String name;
  final String ownerId;
  final String? logoUrl;
  final String? description;
  final int memberCount;
  final int level;
  final DateTime createdAt;

  const Family({
    required this.id,
    required this.name,
    required this.ownerId,
    this.logoUrl,
    this.description,
    this.memberCount = 0,
    this.level = 0,
    required this.createdAt,
  });

  factory Family.fromMap(Map<String, dynamic> map) {
    return Family(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      ownerId: (map['owner_id'] ?? '').toString(),
      logoUrl: map['logo_url']?.toString(),
      description: map['description']?.toString(),
      memberCount:
          (map['member_count'] as num?)?.toInt() ?? 0,
      level: (map['level'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(
            (map['created_at'] ?? '').toString(),
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}
