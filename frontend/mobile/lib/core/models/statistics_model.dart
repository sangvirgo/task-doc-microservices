// lib/core/models/statistics_model.dart

/// Aggregated statistics overview returned by the API Gateway.
class StatisticsOverviewDto {
  const StatisticsOverviewDto({
    required this.scope,
    required this.from,
    required this.to,
    required this.summary,
    required this.taskStatus,
    required this.taskTrend,
    required this.recentActivity,
    this.users,
    this.organizationTasks,
    this.security,
    this.retention,
    this.growthTrend = const [],
  });

  final String scope; // 'ME' | 'ORGANIZATION'
  final String from;
  final String to;
  final StatisticsSummaryDto summary;
  final Map<String, int> taskStatus;
  final List<TaskTrendDto> taskTrend;
  final List<StatisticsActivityDto> recentActivity;
  final UserSummaryDto? users;
  final OrganizationTasksSummaryDto? organizationTasks;
  final SecuritySummaryDto? security;
  final RetentionSummaryDto? retention;
  final List<GrowthTrendDto> growthTrend;

  factory StatisticsOverviewDto.fromJson(Map<String, dynamic> json) {
    final range = json['range'] as Map<String, dynamic>? ?? {};
    final summaryMap = json['summary'] as Map<String, dynamic>? ?? {};
    final taskStatusMap = (json['task_status'] as Map<String, dynamic>?) ?? {};

    return StatisticsOverviewDto(
      scope: json['scope'] as String? ?? 'ORGANIZATION',
      from: range['from'] as String? ?? '',
      to: range['to'] as String? ?? '',
      summary: StatisticsSummaryDto.fromJson(summaryMap),
      taskStatus: taskStatusMap.map(
        (k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0),
      ),
      taskTrend: (json['task_trend'] as List<dynamic>?)
              ?.map((e) => TaskTrendDto.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      recentActivity: (json['recent_activity'] as List<dynamic>?)
              ?.map((e) =>
                  StatisticsActivityDto.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      users: json['users'] != null
          ? UserSummaryDto.fromJson(json['users'] as Map<String, dynamic>)
          : null,
      organizationTasks: json['organization_tasks'] != null
          ? OrganizationTasksSummaryDto.fromJson(
              json['organization_tasks'] as Map<String, dynamic>)
          : null,
      security: json['security'] != null
          ? SecuritySummaryDto.fromJson(
              json['security'] as Map<String, dynamic>)
          : null,
      retention: json['retention'] != null
          ? RetentionSummaryDto.fromJson(
              json['retention'] as Map<String, dynamic>)
          : null,
      growthTrend: (json['growth_trend'] as List<dynamic>?)
              ?.map((e) => GrowthTrendDto.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }
}

class StatisticsSummaryDto {
  const StatisticsSummaryDto({
    required this.totalTasks,
    required this.inProgressTasks,
    required this.approvedTasks,
    required this.overdueTasks,
    required this.visibleDocuments,
    required this.taskDocuments,
    required this.securityAlerts,
  });

  final int totalTasks;
  final int inProgressTasks;
  final int approvedTasks;
  final int overdueTasks;
  final int visibleDocuments;
  final int taskDocuments;
  final int securityAlerts;

  factory StatisticsSummaryDto.fromJson(Map<String, dynamic> json) =>
      StatisticsSummaryDto(
        totalTasks: (json['total_tasks'] as num?)?.toInt() ?? 0,
        inProgressTasks: (json['in_progress_tasks'] as num?)?.toInt() ?? 0,
        approvedTasks: (json['approved_tasks'] as num?)?.toInt() ?? 0,
        overdueTasks: (json['overdue_tasks'] as num?)?.toInt() ?? 0,
        visibleDocuments: (json['visible_documents'] as num?)?.toInt() ?? 0,
        taskDocuments: (json['task_documents'] as num?)?.toInt() ?? 0,
        securityAlerts: (json['security_alerts'] as num?)?.toInt() ?? 0,
      );
}

class TaskTrendDto {
  const TaskTrendDto({
    required this.date,
    required this.created,
    required this.completed,
  });

  final String date;
  final int created;
  final int completed;

  factory TaskTrendDto.fromJson(Map<String, dynamic> json) => TaskTrendDto(
        date: json['date'] as String? ?? '',
        created: (json['created'] as num?)?.toInt() ?? 0,
        completed: (json['completed'] as num?)?.toInt() ?? 0,
      );
}

class StatisticsActivityDto {
  const StatisticsActivityDto({
    required this.id,
    required this.type,
    required this.message,
    required this.createdAt,
  });

  final String id;
  final String type;
  final String message;
  final DateTime createdAt;

  factory StatisticsActivityDto.fromJson(Map<String, dynamic> json) =>
      StatisticsActivityDto(
        id: json['id'] as String? ?? '',
        type: json['type'] as String? ?? '',
        message: json['message'] as String? ?? '',
        createdAt: json['created_at'] != null
            ? DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()
            : DateTime.now(),
      );
}

class UserSummaryDto {
  const UserSummaryDto({
    required this.total,
    required this.activeEmployees,
    required this.lockedUsers,
  });

  final int total;
  final int activeEmployees;
  final int lockedUsers;

  factory UserSummaryDto.fromJson(Map<String, dynamic> json) => UserSummaryDto(
        total: (json['total'] as num?)?.toInt() ?? 0,
        activeEmployees: (json['active_employees'] as num?)?.toInt() ?? 0,
        lockedUsers: (json['locked_users'] as num?)?.toInt() ?? 0,
      );
}

class OrganizationTasksSummaryDto {
  const OrganizationTasksSummaryDto({
    required this.total,
    required this.approved,
    required this.overdue,
  });

  final int total;
  final int approved;
  final int overdue;

  factory OrganizationTasksSummaryDto.fromJson(Map<String, dynamic> json) =>
      OrganizationTasksSummaryDto(
        total: (json['total'] as num?)?.toInt() ?? 0,
        approved: (json['approved'] as num?)?.toInt() ?? 0,
        overdue: (json['overdue'] as num?)?.toInt() ?? 0,
      );
}

class SecuritySummaryDto {
  const SecuritySummaryDto({
    required this.openAlerts,
    required this.auditChain,
  });

  final int openAlerts;
  final String auditChain; // 'VALID' | 'INVALID'

  factory SecuritySummaryDto.fromJson(Map<String, dynamic> json) =>
      SecuritySummaryDto(
        openAlerts: (json['open_alerts'] as num?)?.toInt() ?? 0,
        auditChain: json['audit_chain'] as String? ?? 'VALID',
      );
}

class RetentionSummaryDto {
  const RetentionSummaryDto({required this.eligibleDocuments});

  final int eligibleDocuments;

  factory RetentionSummaryDto.fromJson(Map<String, dynamic> json) =>
      RetentionSummaryDto(
        eligibleDocuments:
            (json['eligible_documents'] as num?)?.toInt() ?? 0,
      );
}

class GrowthTrendDto {
  const GrowthTrendDto({
    required this.date,
    required this.users,
    required this.tasks,
  });

  final String date;
  final int users;
  final int tasks;

  factory GrowthTrendDto.fromJson(Map<String, dynamic> json) => GrowthTrendDto(
        date: json['date'] as String? ?? '',
        users: (json['users'] as num?)?.toInt() ?? 0,
        tasks: (json['tasks'] as num?)?.toInt() ?? 0,
      );
}
