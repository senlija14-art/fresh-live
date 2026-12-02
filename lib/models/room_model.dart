

class RoomModel {
  final String id;
  final String title;
  final String category;
  final String hostId;
  final String hostName;
  final String country;
  final String coverUrl;
  final int memberCount;
  final int seatCount;
  final bool isLive;

  const RoomModel({
    required this.id,
    required this.title,
    required this.hostId,
    required this.hostName,
    this.category = 'আড্ডা',
    this.country = 'Bangladesh',
    this.coverUrl = '',
    this.memberCount = 0,
    this.seatCount = 12,
    this.isLive = false,
  });

  factory RoomModel.fromJson(Map<String, dynamic> json) {
    return RoomModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'New Room',
      category: json['category']?.toString() ?? 'আড্ডা',
      hostId: json['host_id']?.toString() ?? '',
      hostName: json['host_name']?.toString() ?? 'Host',
      country: json['country']?.toString() ?? 'Bangladesh',
      coverUrl: json['cover_url']?.toString() ?? '',
      memberCount:
          int.tryParse(json['member_count']?.toString() ?? '') ?? 0,
      seatCount:
          int.tryParse(json['seat_count']?.toString() ?? '') ?? 12,
      isLive: json['is_live'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'host_id': hostId,
      'host_name': hostName,
      'country': country,
      'cover_url': coverUrl,
      'member_count': memberCount,
      'seat_count': seatCount,
      'is_live': isLive,
    };
  }
}
