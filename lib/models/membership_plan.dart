
enum MembershipType {
  vip,
  svip,
}

class MembershipPlan {
  final String id;
  final MembershipType type;
  final String name;
  final int price;
  final int durationDays;
  final List<String> benefits;
  final bool isActive;

  const MembershipPlan({
    required this.id,
    required this.type,
    required this.name,
    required this.price,
    required this.durationDays,
    required this.benefits,
    this.isActive = true,
  });

  bool get isVip => type == MembershipType.vip;

  bool get isSvip => type == MembershipType.svip;

  factory MembershipPlan.fromMap(
    Map<String, dynamic> map,
  ) {
    return MembershipPlan(
      id: (map['id'] ?? '').toString(),
      type: map['type'] == 'svip'
          ? MembershipType.svip
          : MembershipType.vip,
      name: (map['name'] ?? '').toString(),
      price: (map['price'] as num?)?.toInt() ?? 0,
      durationDays:
          (map['duration_days'] as num?)?.toInt() ?? 0,
      benefits: (map['benefits'] as List?)
              ?.map((item) => item.toString())
              .toList() ??
          const [],
      isActive: map['is_active'] == true,
    );
  }
}
