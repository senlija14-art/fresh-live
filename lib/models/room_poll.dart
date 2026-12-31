
class RoomPollOption {
  final String id;
  final String title;
  final int voteCount;

  const RoomPollOption({
    required this.id,
    required this.title,
    this.voteCount = 0,
  });

  factory RoomPollOption.fromMap(Map<String, dynamic> map) {
    return RoomPollOption(
      id: map['id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      voteCount: (map['vote_count'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'vote_count': voteCount,
    };
  }
}

class RoomPoll {
  final String id;
  final String roomId;
  final String creatorId;
  final String question;
  final List<RoomPollOption> options;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? endsAt;

  const RoomPoll({
    required this.id,
    required this.roomId,
    required this.creatorId,
    required this.question,
    required this.options,
    this.isActive = true,
    required this.createdAt,
    this.endsAt,
  });

  bool get isExpired {
    return endsAt != null && DateTime.now().isAfter(endsAt!);
  }

  factory RoomPoll.fromMap(Map<String, dynamic> map) {
    final rawOptions = map['options'] as List? ?? [];

    return RoomPoll(
      id: map['id']?.toString() ?? '',
      roomId: map['room_id']?.toString() ?? '',
      creatorId: map['creator_id']?.toString() ?? '',
      question: map['question']?.toString() ?? '',
      options: rawOptions
          .whereType<Map>()
          .map((item) => RoomPollOption.fromMap(
                Map<String, dynamic>.from(item),
              ))
          .toList(),
      isActive: map['is_active'] as bool? ?? true,
      createdAt: DateTime.tryParse(
            map['created_at']?.toString() ?? '',
          ) ??
          DateTime.now(),
      endsAt: map['ends_at'] == null
          ? null
          : DateTime.tryParse(map['ends_at'].toString()),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'room_id': roomId,
      'creator_id': creatorId,
      'question': question,
      'options': options.map((option) => option.toMap()).toList(),
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
      'ends_at': endsAt?.toIso8601String(),
    };
  }
}
