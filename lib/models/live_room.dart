
class LiveRoom {
  final String roomId;
  final String roomName;
  final String category;
  final int seatCount;
  final int viewerCount;
  final bool isPrivate;
  final String? ownerId;
  final String? coverImageUrl;

  const LiveRoom({
    required this.roomId,
    required this.roomName,
    required this.category,
    required this.seatCount,
    required this.viewerCount,
    required this.isPrivate,
    this.ownerId,
    this.coverImageUrl,
  });

  factory LiveRoom.fromMap(Map<String, dynamic> map) {
    return LiveRoom(
      roomId: (map['room_id'] ?? '').toString(),
      roomName: (
        map['room_name'] ??
        map['name'] ??
        'Live Room'
      ).toString(),
      category: (map['category'] ?? '').toString(),
      seatCount: _toInt(map['seat_count']),
      viewerCount: _toInt(map['viewer_count']),
      isPrivate: map['is_private'] == true,
      ownerId: map['owner_id']?.toString(),
      coverImageUrl: (
        map['cover_image_url'] ??
        map['room_image_url']
      )?.toString(),
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  Map<String, dynamic> toMap() {
    return {
      'room_id': roomId,
      'room_name': roomName,
      'category': category,
      'seat_count': seatCount,
      'viewer_count': viewerCount,
      'is_private': isPrivate,
      if (ownerId != null) 'owner_id': ownerId,
      if (coverImageUrl != null)
        'cover_image_url': coverImageUrl,
    };
  }
}
