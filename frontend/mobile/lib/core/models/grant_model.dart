// lib/core/models/grant_model.dart

// Permission Grant domain model. Mirrors GrantDto from the backend.

class GrantDto {
  const GrantDto({
    required this.id,
    required this.grantorId,
    required this.actorId,
    required this.resourceType,
    required this.resourceId,
    required this.permissions,
    required this.taskId,
    required this.expiresAt,
    required this.effectiveExpiresAt,
    required this.status,
    required this.createdAt,
    this.revokedAt,
    this.parentGrantId,
    this.documentTitle,
  });

  final String id;
  final String grantorId;
  final String actorId;
  final String resourceType;
  final String resourceId;
  final List<String> permissions;
  final String taskId;
  final DateTime expiresAt;
  final DateTime effectiveExpiresAt;
  final String status; // ACTIVE | REVOKED | EXPIRED
  final DateTime? revokedAt;
  final String? parentGrantId;
  final DateTime createdAt;
  final String? documentTitle;

  bool get isActive => status == 'ACTIVE';
  bool get isExpired => status == 'EXPIRED' || DateTime.now().isAfter(effectiveExpiresAt);

  static const List<String> allDocumentPermissions = [
    'PREVIEW',
    'DOWNLOAD',
    'SHARE',
    'DISPOSE',
  ];

  static String formatPermission(String permission) {
    switch (permission.toUpperCase()) {
      case 'PREVIEW':
        return 'Xem trước (PREVIEW)';
      case 'DOWNLOAD':
        return 'Tải xuống (DOWNLOAD)';
      case 'SHARE':
        return 'Ủy quyền / Chia sẻ (SHARE)';
      case 'DISPOSE':
        return 'Tiêu hủy (DISPOSE)';
      default:
        return permission;
    }
  }

  static String formatPermissionShort(String permission) {
    switch (permission.toUpperCase()) {
      case 'PREVIEW':
        return 'Xem trước';
      case 'DOWNLOAD':
        return 'Tải xuống';
      case 'SHARE':
        return 'Chia sẻ';
      case 'DISPOSE':
        return 'Tiêu hủy';
      default:
        return permission;
    }
  }

  factory GrantDto.fromJson(Map<String, dynamic> json) => GrantDto(
        id: json['id'] as String,
        grantorId: json['grantor_id'] as String,
        actorId: json['actor_id'] as String,
        resourceType: json['resource_type'] as String,
        resourceId: json['resource_id'] as String,
        permissions: (json['permissions'] as List<dynamic>)
            .map((e) => e.toString())
            .toList(),
        taskId: json['task_id'] as String,
        expiresAt: DateTime.parse(json['expires_at'] as String),
        effectiveExpiresAt:
            DateTime.parse(json['effective_expires_at'] as String),
        status: json['status'] as String,
        revokedAt: json['revoked_at'] != null
            ? DateTime.parse(json['revoked_at'] as String)
            : null,
        parentGrantId: json['parent_grant_id'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
        documentTitle: (json['document_title'] ?? json['documentTitle']) as String?,
      );
}
