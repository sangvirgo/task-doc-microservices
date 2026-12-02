// lib/core/models/task_model.dart

// Task domain models. Mirrors TaskDto, AncestorTaskSummaryDto,
// TaskCommentDto, and TaskActivityDto from the backend.

/// Canonical task statuses — never invent additional values.
enum TaskStatus {
  created,
  assigned,
  inProgress,
  waitingReview,
  approved,
  needRevision,
  rejected,
  cancelled;

  static TaskStatus fromString(String value) {
    return switch (value) {
      'CREATED' => created,
      'ASSIGNED' => assigned,
      'IN_PROGRESS' => inProgress,
      'WAITING_REVIEW' => waitingReview,
      'APPROVED' => approved,
      'NEED_REVISION' => needRevision,
      'REJECTED' => rejected,
      'CANCELLED' => cancelled,
      _ => created,
    };
  }

  String toBackendString() {
    return switch (this) {
      created => 'CREATED',
      assigned => 'ASSIGNED',
      inProgress => 'IN_PROGRESS',
      waitingReview => 'WAITING_REVIEW',
      approved => 'APPROVED',
      needRevision => 'NEED_REVISION',
      rejected => 'REJECTED',
      cancelled => 'CANCELLED',
    };
  }

  String get displayLabel => switch (this) {
        created => 'Đã tạo',
        assigned => 'Đã giao',
        inProgress => 'Đang làm',
        waitingReview => 'Chờ đánh giá',
        approved => 'Đã duyệt',
        needRevision => 'Cần sửa đổi',
        rejected => 'Bị từ chối',
        cancelled => 'Đã hủy',
      };

  bool get isTerminal =>
      this == approved || this == rejected || this == cancelled;
}

class TaskDto {
  const TaskDto({
    required this.id,
    required this.title,
    required this.status,
    required this.creatorId,
    required this.createdAt,
    required this.updatedAt,
    required this.isBlocked,
    required this.isOverdue,
    this.description,
    this.assigneeId,
    this.reviewerId,
    this.parentTaskId,
    this.deadline,
    this.blockReason,
    this.completionResult,
    this.completionPercentage = 0.0,
    this.childTaskCount = 0,
    this.approvedChildTaskCount = 0,
    this.completionColor = 'YELLOW',
    this.children = const [],
  });

  final String id;
  final String title;
  final String? description;
  final TaskStatus status;
  final String creatorId;
  final String? assigneeId;
  final String? reviewerId;
  final String? parentTaskId;
  final DateTime? deadline;
  final bool isBlocked;
  final bool isOverdue;
  final String? blockReason;
  final String? completionResult;
  final double completionPercentage;
  final int childTaskCount;
  final int approvedChildTaskCount;
  final String completionColor;
  final List<TaskChildSummaryDto> children;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory TaskDto.fromJson(Map<String, dynamic> json) => TaskDto(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String?,
        status: TaskStatus.fromString(json['status'] as String),
        creatorId: json['creator_id'] as String,
        assigneeId: json['assignee_id'] as String?,
        reviewerId: json['reviewer_id'] as String?,
        parentTaskId: json['parent_task_id'] as String?,
        deadline: json['deadline'] != null
            ? DateTime.parse(json['deadline'] as String)
            : null,
        isBlocked: (json['blocked'] as bool?) ?? false,
        isOverdue: (json['is_overdue'] as bool?) ?? false,
        blockReason: json['blocked_reason'] as String?,
        completionResult: json['result'] as String?,
        completionPercentage: (json['completion_percentage'] as num?)?.toDouble() ?? 0.0,
        childTaskCount: (json['child_task_count'] as num?)?.toInt() ?? 0,
        approvedChildTaskCount: (json['approved_child_task_count'] as num?)?.toInt() ?? 0,
        completionColor: json['completion_color'] as String? ?? 'YELLOW',
        children: (json['children'] as List<dynamic>?)
                ?.map((e) => TaskChildSummaryDto.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: DateTime.parse(json['updated_at'] as String),
      );
}

class TaskChildSummaryDto {
  const TaskChildSummaryDto({
    required this.id,
    required this.title,
    required this.status,
    required this.creatorId,
    this.assigneeId,
    this.reviewerId,
    this.deadline,
    required this.isOverdue,
  });

  final String id;
  final String title;
  final TaskStatus status;
  final String creatorId;
  final String? assigneeId;
  final String? reviewerId;
  final DateTime? deadline;
  final bool isOverdue;

  factory TaskChildSummaryDto.fromJson(Map<String, dynamic> json) =>
      TaskChildSummaryDto(
        id: json['id'] as String,
        title: json['title'] as String,
        status: TaskStatus.fromString(json['status'] as String),
        creatorId: json['creator_id'] as String,
        assigneeId: json['assignee_id'] as String?,
        reviewerId: json['reviewer_id'] as String?,
        deadline: json['deadline'] != null
            ? DateTime.parse(json['deadline'] as String)
            : null,
        isOverdue: (json['is_overdue'] as bool?) ?? false,
      );
}

/// Summary returned when the requester has ancestor oversight but is not a direct participant.
class AncestorTaskSummaryDto {
  const AncestorTaskSummaryDto({
    required this.title,
    required this.status,
    required this.isOverdue,
    this.assignee,
    this.deadline,
    this.completionResult,
  });

  final String title;
  final String status;
  final String? assignee;
  final String? deadline;
  final bool isOverdue;
  final String? completionResult;

  factory AncestorTaskSummaryDto.fromJson(Map<String, dynamic> json) =>
      AncestorTaskSummaryDto(
        title: json['title'] as String,
        status: json['status'] as String,
        assignee: json['assignee'] as String?,
        deadline: json['deadline'] as String?,
        isOverdue: (json['is_overdue'] as bool?) ?? false,
        completionResult: json['completion_result'] as String?,
      );
}

class TaskCommentDto {
  const TaskCommentDto({
    required this.id,
    required this.taskId,
    required this.authorId,
    required this.content,
    required this.createdAt,
  });

  final String id;
  final String taskId;
  final String authorId;
  final String content;
  final DateTime createdAt;

  factory TaskCommentDto.fromJson(Map<String, dynamic> json) =>
      TaskCommentDto(
        id: json['id'] as String,
        taskId: (json['task_id'] as String?) ?? '',
        authorId: (json['author_id'] as String?) ?? '',
        content: (json['content'] as String?) ?? '',
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}

class TaskActivityDto {
  const TaskActivityDto({
    required this.id,
    required this.taskId,
    required this.actorId,
    required this.type,
    required this.createdAt,
    this.summary,
    this.metadata,
  });

  final String id;
  final String taskId;
  final String actorId;
  final String type;
  final String? summary;
  final Map<String, dynamic>? metadata;
  final DateTime createdAt;

  factory TaskActivityDto.fromJson(Map<String, dynamic> json) =>
      TaskActivityDto(
        id: (json['id'] as String?) ?? '',
        taskId: (json['task_id'] as String?) ?? (json['taskId'] as String?) ?? '',
        actorId: (json['actor_id'] as String?) ?? (json['user_id'] as String?) ?? '',
        type: (json['activity_type'] as String?) ?? (json['type'] as String?) ?? 'ACTIVITY',
        summary: json['summary'] as String?,
        metadata: json['metadata'] as Map<String, dynamic>?,
        createdAt: json['created_at'] != null
            ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
            : DateTime.now(),
      );

  String get displayType {
    if (summary != null && summary!.isNotEmpty) {
      return summary!;
    }
    return type
        .replaceAll('_', ' ')
        .toLowerCase()
        .replaceFirstMapped(RegExp(r'^.'), (m) => m.group(0)!.toUpperCase());
  }
}

class TaskParticipantDto {
  const TaskParticipantDto({
    required this.userId,
    required this.taskId,
    required this.role,
    required this.createdAt,
  });

  final String userId;
  final String taskId;
  final String role;
  final DateTime createdAt;

  factory TaskParticipantDto.fromJson(Map<String, dynamic> json) =>
      TaskParticipantDto(
        userId: (json['user_id'] as String?) ?? (json['userId'] as String?) ?? '',
        taskId: (json['task_id'] as String?) ?? (json['taskId'] as String?) ?? '',
        role: (json['role'] as String?) ?? 'PARTICIPANT',
        createdAt: json['added_at'] != null
            ? DateTime.tryParse(json['added_at'].toString()) ?? DateTime.now()
            : (json['created_at'] != null
                ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
                : DateTime.now()),
      );
}

class TaskSubmissionDto {
  const TaskSubmissionDto({
    required this.id,
    required this.taskId,
    required this.authorId,
    required this.content,
    required this.status,
    this.reviewerId,
    this.reviewComment,
    this.reviewedAt,
    required this.createdAt,
  });

  final String id;
  final String taskId;
  final String authorId;
  final String content;
  final String status; // 'PENDING' | 'APPROVED' | 'NEED_REVISION' | 'REJECTED'
  final String? reviewerId;
  final String? reviewComment;
  final DateTime? reviewedAt;
  final DateTime createdAt;

  // Backward compatibility alias for submitterId
  String get submitterId => authorId;

  bool get isApproved => status == 'APPROVED';
  bool get isPending => status == 'PENDING' || status == 'WAITING_REVIEW';
  bool get isRevisionNeeded => status == 'NEED_REVISION';
  bool get isRejected => status == 'REJECTED';

  String get statusDisplayLabel => switch (status) {
        'APPROVED' => 'Đã duyệt',
        'NEED_REVISION' => 'Cần sửa đổi',
        'REJECTED' => 'Từ chối',
        'PENDING' || 'WAITING_REVIEW' => 'Chờ đánh giá',
        _ => status,
      };

  factory TaskSubmissionDto.fromJson(Map<String, dynamic> json) =>
      TaskSubmissionDto(
        id: json['id'] as String,
        taskId: (json['task_id'] as String?) ?? '',
        authorId: (json['author_id'] as String?) ??
            (json['submitter_id'] as String?) ??
            '',
        content: (json['content'] as String?) ?? '',
        status: (json['status'] as String?) ?? 'PENDING',
        reviewerId: json['reviewer_id'] as String?,
        reviewComment: json['review_comment'] as String?,
        reviewedAt: json['reviewed_at'] != null
            ? DateTime.tryParse(json['reviewed_at'] as String)
            : null,
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}
