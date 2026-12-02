// lib/features/admin/admin_models.dart

import '../../core/models/grant_model.dart';
import '../../core/models/user_model.dart';

export '../../core/models/grant_model.dart' show GrantDto;

class SecurityAlertDto {
  const SecurityAlertDto({
    required this.id,
    required this.ruleId,
    required this.severity,
    required this.actorId,
    required this.description,
    required this.status,
    required this.resolvedAt,
    required this.resolvedBy,
    required this.createdAt,
    this.metadata,
  });

  final String id;
  final String ruleId;
  final String severity;
  final String? actorId;
  final String description;
  final String status;
  final String? resolvedAt;
  final String? resolvedBy;
  final DateTime createdAt;
  final Map<String, dynamic>? metadata;

  bool get isOpen => status == 'OPEN';

  factory SecurityAlertDto.fromJson(Map<String, dynamic> json) =>
      SecurityAlertDto(
        id: json['id'] as String,
        ruleId: json['rule_id'] as String,
        severity: json['severity'] as String,
        actorId: json['actor_id'] as String?,
        description: json['description'] as String,
        status: json['status'] as String,
        resolvedAt: json['resolved_at'] as String?,
        resolvedBy: json['resolved_by'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
        metadata: json['metadata'] as Map<String, dynamic>?,
      );
}

class SecurityRuleDto {
  const SecurityRuleDto({
    required this.id,
    required this.name,
    required this.description,
    required this.ruleType,
    required this.threshold,
    required this.windowMinutes,
    required this.enabled,
    required this.action,
    required this.sendAlertEmail,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String? description;
  final String ruleType;
  final int threshold;
  final int windowMinutes;
  final bool enabled;
  final String action;
  final bool sendAlertEmail;
  final DateTime createdAt;

  factory SecurityRuleDto.fromJson(Map<String, dynamic> json) =>
      SecurityRuleDto(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        ruleType: json['rule_type'] as String,
        threshold: json['threshold'] as int,
        windowMinutes: json['window_minutes'] as int,
        enabled: json['enabled'] as bool,
        action: json['action'] as String,
        sendAlertEmail: (json['send_alert_email'] as bool?) ?? true,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}

class AuditEventDto {
  const AuditEventDto({
    required this.id,
    required this.eventType,
    required this.occurredAt,
    required this.actorId,
    required this.resourceType,
    required this.resourceId,
    required this.sequenceNumber,
    required this.currentHash,
    this.eventId,
    this.payload,
  });

  final String id;
  final String eventType;
  final DateTime occurredAt;
  final String? actorId;
  final String resourceType;
  final String resourceId;
  final int sequenceNumber;
  final String currentHash;
  final String? eventId;
  final Map<String, dynamic>? payload;

  factory AuditEventDto.fromJson(Map<String, dynamic> json) => AuditEventDto(
        id: (json['id'] ?? json['event_id']) as String,
        eventType: json['event_type'] as String,
        occurredAt: DateTime.parse(json['occurred_at'] as String),
        actorId: json['actor_id'] as String?,
        resourceType: json['resource_type'] as String,
        resourceId: json['resource_id'] as String,
        sequenceNumber: (json['sequence_number'] as num?)?.toInt() ?? 0,
        currentHash: (json['current_hash'] as String?) ?? '',
        eventId: json['event_id'] as String?,
        payload: json['payload'] as Map<String, dynamic>?,
      );
}

class AuditChainHeadDto {
  const AuditChainHeadDto({
    required this.lastHash,
    required this.lastEventId,
    required this.sequence,
  });

  final String lastHash;
  final String? lastEventId;
  final int sequence;

  factory AuditChainHeadDto.fromJson(Map<String, dynamic> json) =>
      AuditChainHeadDto(
        lastHash: json['last_hash'] as String,
        lastEventId: json['last_event_id'] as String?,
        sequence: json['sequence'] as int,
      );
}

class AuditVerifyResultDto {
  const AuditVerifyResultDto({required this.valid, this.brokenAt});

  final bool valid;
  final int? brokenAt;

  factory AuditVerifyResultDto.fromJson(Map<String, dynamic> json) =>
      AuditVerifyResultDto(
        valid: json['valid'] as bool,
        brokenAt: json['broken_at'] as int?,
      );
}

// ── Infrastructure Models ──────────────────────────────────────────────────

class RabbitMqQueueDto {
  const RabbitMqQueueDto({
    required this.name,
    required this.messages,
    required this.consumers,
    required this.state,
  });

  final String name;
  final int messages;
  final int consumers;
  final String state;

  factory RabbitMqQueueDto.fromJson(Map<String, dynamic> json) =>
      RabbitMqQueueDto(
        name: json['name'] as String? ?? 'unknown',
        messages: (json['messages'] as num?)?.toInt() ?? 0,
        consumers: (json['consumers'] as num?)?.toInt() ?? 0,
        state: json['state'] as String? ?? 'idle',
      );
}

class RabbitMqStatusDto {
  const RabbitMqStatusDto({
    required this.ok,
    this.node,
    this.version,
    this.queues = const [],
    this.error,
  });

  final bool ok;
  final String? node;
  final String? version;
  final List<RabbitMqQueueDto> queues;
  final String? error;

  factory RabbitMqStatusDto.fromJson(Map<String, dynamic> json) =>
      RabbitMqStatusDto(
        ok: json['ok'] as bool? ?? false,
        node: json['node'] as String?,
        version: json['version'] as String?,
        queues: (json['queues'] as List<dynamic>?)
                ?.map((e) => RabbitMqQueueDto.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        error: json['error'] as String?,
      );
}

class MinIoBucketDto {
  const MinIoBucketDto({
    required this.name,
    required this.objects,
    required this.bytes,
  });

  final String name;
  final int objects;
  final int bytes;

  factory MinIoBucketDto.fromJson(Map<String, dynamic> json) => MinIoBucketDto(
        name: json['name'] as String? ?? 'unknown',
        objects: (json['objects'] as num?)?.toInt() ?? 0,
        bytes: (json['bytes'] as num?)?.toInt() ?? 0,
      );
}

class MinIoStatusDto {
  const MinIoStatusDto({
    required this.ok,
    this.buckets = const [],
    this.totalObjects,
    this.totalBytes,
    this.error,
  });

  final bool ok;
  final List<MinIoBucketDto> buckets;
  final int? totalObjects;
  final int? totalBytes;
  final String? error;

  factory MinIoStatusDto.fromJson(Map<String, dynamic> json) => MinIoStatusDto(
        ok: json['ok'] as bool? ?? false,
        buckets: (json['buckets'] as List<dynamic>?)
                ?.map((e) => MinIoBucketDto.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        totalObjects: (json['total_objects'] as num?)?.toInt(),
        totalBytes: (json['total_bytes'] as num?)?.toInt(),
        error: json['error'] as String?,
      );
}

class InfraStatusDto {
  const InfraStatusDto({
    required this.status,
    required this.rabbitmq,
    required this.minio,
    required this.checkedAt,
  });

  final String status;
  final RabbitMqStatusDto rabbitmq;
  final MinIoStatusDto minio;
  final DateTime checkedAt;

  bool get isHealthy => rabbitmq.ok && minio.ok;

  factory InfraStatusDto.fromJson(Map<String, dynamic> json) {
    final rmq = RabbitMqStatusDto.fromJson(
        (json['rabbitmq'] as Map<String, dynamic>?) ?? {});
    final minio = MinIoStatusDto.fromJson(
        (json['minio'] as Map<String, dynamic>?) ?? {});
    final isOk = rmq.ok && minio.ok;
    final status =
        json['status'] as String? ?? (isOk ? 'HEALTHY' : 'DEGRADED');

    final dateStr = (json['generated_at'] ?? json['checked_at']) as String?;

    return InfraStatusDto(
      status: status,
      rabbitmq: rmq,
      minio: minio,
      checkedAt: dateStr != null ? DateTime.parse(dateStr) : DateTime.now(),
    );
  }
}

class AdminDashboardDto {
  const AdminDashboardDto({
    required this.users,
    required this.alerts,
    required this.rules,
    required this.auditEvents,
    required this.chainHead,
    this.infraStatus,
    this.grants = const [],
  });

  final List<UserDto> users;
  final List<SecurityAlertDto> alerts;
  final List<SecurityRuleDto> rules;
  final List<AuditEventDto> auditEvents;
  final AuditChainHeadDto chainHead;
  final InfraStatusDto? infraStatus;
  final List<GrantDto> grants;
}
