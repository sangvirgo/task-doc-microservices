// lib/core/models/notification_model.dart

// Notification domain models.

enum NotificationChannel { inApp, email }

class NotificationDto {
  const NotificationDto({
    required this.id,
    required this.recipientId,
    required this.type,
    required this.title,
    required this.body,
    required this.channel,
    required this.createdAt,
    this.readAt,
    this.metadata,
  });

  final String id;
  final String recipientId;
  final String type;
  final String title;
  final String body;
  final NotificationChannel channel;
  final DateTime? readAt;
  final Map<String, dynamic>? metadata;
  final DateTime createdAt;

  bool get isRead => readAt != null;

  factory NotificationDto.fromJson(Map<String, dynamic> json) =>
      NotificationDto(
        id: json['id'] as String,
        recipientId: json['recipient_id'] as String,
        type: json['type'] as String,
        title: json['title'] as String,
        body: json['body'] as String,
        channel: (json['channel'] as String?) == 'EMAIL'
            ? NotificationChannel.email
            : NotificationChannel.inApp,
        readAt: json['read_at'] != null
            ? DateTime.parse(json['read_at'] as String)
            : null,
        metadata: json['metadata'] as Map<String, dynamic>?,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}

class NotificationPreferenceDto {
  const NotificationPreferenceDto({
    required this.userId,
    required this.emailEnabled,
    required this.inAppEnabled,
  });

  final String userId;
  final bool emailEnabled;
  final bool inAppEnabled;

  factory NotificationPreferenceDto.fromJson(Map<String, dynamic> json) =>
      NotificationPreferenceDto(
        userId: json['user_id'] as String,
        emailEnabled: (json['email_enabled'] as bool?) ?? true,
        inAppEnabled: (json['in_app_enabled'] as bool?) ?? true,
      );

  Map<String, dynamic> toJson() => {
        'email_enabled': emailEnabled,
        'in_app_enabled': inAppEnabled,
      };
}
