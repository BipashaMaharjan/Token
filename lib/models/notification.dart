class Notification {
  final int id;
  final String userId;
  final String title;
  final String message;
  final String? tokenId;
  final bool isRead;
  final DateTime createdAt;

  Notification({
    required this.id,
    required this.userId,
    required this.title,
    required this.message,
    this.tokenId,
    required this.isRead,
    required this.createdAt,
  });

  factory Notification.fromJson(Map<String, dynamic> json) => Notification(
        id: json['id'],
        userId: json['user_id'],
        title: json['title'],
        message: json['message'],
        tokenId: json['token_id'],
        isRead: json['is_read'] ?? false,
        createdAt: DateTime.parse(json['created_at']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'title': title,
        'message': message,
        'token_id': tokenId,
        'is_read': isRead,
        'created_at': createdAt.toIso8601String(),
      };
}