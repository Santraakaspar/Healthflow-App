
class Message {
  final int? id;
  final String senderId;
  final String receiverId;
  final String content;
  final DateTime timestamp;
  final bool isRead;
  final String? attachmentPath;
  final String? attachmentType;

  Message({
    this.id,
    required this.senderId,
    required this.receiverId,
    required this.content,
    required this.timestamp,
    this.isRead = false,
    this.attachmentPath,
    this.attachmentType,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'sender_id': senderId,
        'receiver_id': receiverId,
        'content': content,
        'timestamp': timestamp.toIso8601String(),
        'is_read': isRead ? 1 : 0,
        'attachment_path': attachmentPath,
        'attachment_type': attachmentType,
      };

  factory Message.fromJson(Map<String, dynamic> json) => Message(
        id: json['id'],
        senderId: json['sender_id'],
        receiverId: json['receiver_id'],
        content: json['content'],
        timestamp: DateTime.parse(json['timestamp']),
        isRead: json['is_read'] == 1,
        attachmentPath: json['attachment_path'],
        attachmentType: json['attachment_type'],
      );
}
