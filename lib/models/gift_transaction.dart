
class GiftTransaction {
  final String id;
  final String senderId;
  final String receiverId;
  final String giftId;
  final String? roomId;
  final int quantity;
  final int totalCoins;
  final DateTime createdAt;

  const GiftTransaction({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.giftId,
    this.roomId,
    required this.quantity,
    required this.totalCoins,
    required this.createdAt,
  });

  factory GiftTransaction.fromMap(
    Map<String, dynamic> map,
  ) {
    return GiftTransaction(
      id: (map['id'] ?? '').toString(),
      senderId: (map['sender_id'] ?? '').toString(),
      receiverId: (map['receiver_id'] ?? '').toString(),
      giftId: (map['gift_id'] ?? '').toString(),
      roomId: map['room_id']?.toString(),
      quantity: (map['quantity'] as num?)?.toInt() ?? 1,
      totalCoins:
          (map['total_coins'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(
            (map['created_at'] ?? '').toString(),
          ) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}
