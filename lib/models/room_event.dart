
class RoomEvent {
  final String id;
  final String roomId;
  final String creatorId;
  final String title;
  final String description;
  final String eventType;
  final DateTime startAt;
  final DateTime? endAt;
  final bool isActive;
  final int participantCount;

  const RoomEvent({
    required this.id,
    required this.roomId,
    required this.creatorId,
    required this.title,
    this.description = '',
    this.eventType = 'general',
    required this.startAt,
    this.endAt,
    this.isActive = true,
    this.participantCount = 0,
  });

  bool get hasStarted {
    return !DateTime.now().isBefore(startAt);
  }

  bool get hasEnded {
    return endAt != null && DateTime.now().isAfter(endAt!);
  }

  factory RoomEvent.fromMap(Map<String, dynamic> map) {
    return RoomEvent(
      id: map['id']?.toString() ?? '',
      roomId: map['room_id']?.toString() ?? '',
      creatorId: map['creator_id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      eventType: map['event_type']?.toString() ?? 'general',
      startAt: DateTime.tryParse(
            map['start_at']?.toString() ?? '',
          ) ??
          DateTime.now(),
      endAt: map['end_at'] == null
          ? null
          : DateTime.tryParse(map['end_at'].toString()),
      isActive: map['is_active'] as bool? ?? true,
      participantCount:
          (map['participant_count'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'room_id': roomId,
      'creator_id': creatorId,
      'title': title,
      'description': description,
      'event_type': eventType,
      'start_at': startAt.toIso8601String(),
      'end_at': endAt?.toIso8601String(),
      'is_active': isActive,
      'participant_count': participantCount,
    };
  }
}
