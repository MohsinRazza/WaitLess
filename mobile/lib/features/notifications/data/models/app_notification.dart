enum NotificationType {
  milestone,
  etaUpdate,
  reminder,
  prescription,
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.sentAt,
    this.read = false,
  });

  final String id;
  final NotificationType type;
  final String title;
  final String message;
  final DateTime sentAt;
  final bool read;

  AppNotification copyWith({bool? read}) {
    return AppNotification(
      id: id,
      type: type,
      title: title,
      message: message,
      sentAt: sentAt,
      read: read ?? this.read,
    );
  }
}
