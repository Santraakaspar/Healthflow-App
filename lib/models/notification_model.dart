
class NotificationModel {
  final int? id;
  final String userId;
  final String title;
  final String body;
  final String type; // 'appointment', 'message', 'system'
  final DateTime timestamp;
  final bool isRead;

  NotificationModel({
    this.id,
    required this.userId,
    required this.title,
    required this.body,
    required this.type,
    required this.timestamp,
    this.isRead = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'title': title,
        'body': body,
        'type': type,
        'timestamp': timestamp.toIso8601String(),
        'is_read': isRead ? 1 : 0,
      };

  factory NotificationModel.fromJson(Map<String, dynamic> json) => NotificationModel(
        id: json['id'],
        userId: json['user_id'],
        title: json['title'],
        body: json['body'],
        type: json['type'],
        timestamp: DateTime.parse(json['timestamp']),
        isRead: json['is_read'] == 1,
      );
}
