// lib/core/models/task_document_model.dart

// Task-document link model returned by the backend task-document endpoint.

class TaskDocumentDto {
  const TaskDocumentDto({
    required this.associationId,
    required this.taskId,
    required this.documentId,
    required this.title,
    required this.documentType,
    required this.securityLevel,
    required this.currentVersion,
    required this.attachedBy,
    required this.attachedAt,
    required this.permissions,
    this.effectiveExpiresAt,
  });

  final String associationId;
  final String taskId;
  final String documentId;
  final String title;
  final String documentType;
  final String securityLevel;
  final int currentVersion;
  final String attachedBy;
  final DateTime attachedAt;
  final List<String> permissions;
  final DateTime? effectiveExpiresAt;

  factory TaskDocumentDto.fromJson(Map<String, dynamic> json) =>
      TaskDocumentDto(
        associationId: json['association_id'] as String,
        taskId: json['task_id'] as String,
        documentId: json['document_id'] as String,
        title: json['title'] as String,
        documentType: json['document_type'] as String,
        securityLevel: json['security_level'] as String,
        currentVersion: (json['current_version'] as num?)?.toInt() ?? 1,
        attachedBy: json['attached_by'] as String,
        attachedAt: DateTime.parse(json['attached_at'] as String),
        permissions: (json['permissions'] as List<dynamic>? ?? const [])
            .map((e) => e.toString())
            .toList(),
        effectiveExpiresAt: json['effective_expires_at'] != null
            ? DateTime.tryParse(json['effective_expires_at'] as String)
            : null,
      );
}
