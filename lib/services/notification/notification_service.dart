class NotificationService {
  final List<Map<String, dynamic>> _notifications = [];

  List<Map<String, dynamic>> get notifications {
    return List.unmodifiable(_notifications);
  }

  void addNotification({
    required String title,
    required String message,
    String type = 'general',
  }) {
    _notifications.insert(0, {
      'title': title,
      'message': message,
      'type': type,
      'is_read': false,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  void markAsRead(int index) {
    if (index < 0 || index >= _notifications.length) return;

    _notifications[index]['is_read'] = true;
  }

  void markAllAsRead() {
    for (final notification in _notifications) {
      notification['is_read'] = true;
    }
  }

  void clearNotifications() {
    _notifications.clear();
  }

  int get unreadCount {
    return _notifications.where((item) {
      return item['is_read'] == false;
    }).length;
  }
}
