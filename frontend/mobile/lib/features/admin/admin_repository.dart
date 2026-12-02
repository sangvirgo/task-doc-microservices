import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/endpoints.dart';
import '../../core/errors/app_error.dart';
import '../../core/models/user_model.dart';
import 'admin_models.dart';

class AdminRepository {
  const AdminRepository({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<AdminDashboardDto> loadDashboard() async {
    final users = await listUsers();
    final alerts = await listAlerts();
    final rules = await listRules();
    final auditEvents = await listAuditEvents(limit: 50);
    final chainHead = await getChainHead();

    InfraStatusDto? infraStatus;
    try {
      infraStatus = await getInfraStatus();
    } catch (_) {
      infraStatus = null;
    }

    return AdminDashboardDto(
      users: users,
      alerts: alerts,
      rules: rules,
      auditEvents: auditEvents,
      chainHead: chainHead,
      infraStatus: infraStatus,
    );
  }

  Future<List<UserDto>> listUsers() async {
    try {
      final response = await _apiClient.get(
        Endpoints.users,
        queryParameters: {'page_size': 100},
      );
      _assertSuccess(response);
      return _readList(
        response.data,
        endpoint: Endpoints.users,
        fromJson: UserDto.fromJson,
      );
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<List<UserDto>> listMemberDirectory() async {
    try {
      final response = await _apiClient.get(
        Endpoints.userDirectory,
        queryParameters: {'page_size': 100},
      );
      _assertSuccess(response);
      return _readList(
        response.data,
        endpoint: Endpoints.userDirectory,
        fromJson: UserDto.fromDirectoryJson,
      );
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<UserDto> lockUser(String id) async {
    try {
      final response = await _apiClient.post(Endpoints.lockUser(id));
      _assertSuccess(response);
      return UserDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<UserDto> unlockUser(String id) async {
    try {
      final response = await _apiClient.post(Endpoints.unlockUser(id));
      _assertSuccess(response);
      return UserDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<UserDto> grantCapability(String id, String capability) async {
    try {
      final response = await _apiClient.post(
        Endpoints.grantCapability(id),
        data: {'capability': capability},
      );
      _assertSuccess(response);
      return UserDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<UserDto> revokeCapability(String id, String capability) async {
    try {
      final response = await _apiClient.delete(
        Endpoints.revokeCapability(id, capability),
      );
      _assertSuccess(response);
      return UserDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<List<SecurityAlertDto>> listAlerts({
    String? status,
    String? severity,
    String? ruleId,
    String? actorId,
    int limit = 100,
  }) async {
    try {
      final query = <String, dynamic>{'page_size': limit};
      if (status != null && status.isNotEmpty) query['status'] = status;
      if (severity != null && severity.isNotEmpty) query['severity'] = severity;
      if (ruleId != null && ruleId.isNotEmpty) query['rule_id'] = ruleId;
      if (actorId != null && actorId.isNotEmpty) query['actor_id'] = actorId;

      final response = await _apiClient.get(
        Endpoints.alerts,
        queryParameters: query,
      );
      _assertSuccess(response);
      return _readList(
        response.data,
        endpoint: Endpoints.alerts,
        fromJson: SecurityAlertDto.fromJson,
      );
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<SecurityAlertDto> resolveAlert(String id, String resolvedBy) async {
    try {
      final response = await _apiClient.post(
        Endpoints.resolveAlert(id),
        data: {'resolved_by': resolvedBy},
      );
      _assertSuccess(response);
      return SecurityAlertDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<List<SecurityRuleDto>> listRules() async {
    try {
      final response = await _apiClient.get(
        Endpoints.monitoringRules,
        queryParameters: {'page_size': 100},
      );
      _assertSuccess(response);
      return _readList(
        response.data,
        endpoint: Endpoints.monitoringRules,
        fromJson: SecurityRuleDto.fromJson,
      );
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<SecurityRuleDto> toggleRule(String id, bool enabled) async {
    try {
      final response = await _apiClient.put(
        Endpoints.toggleMonitoringRule(id),
        data: {'enabled': enabled},
      );
      _assertSuccess(response);
      return SecurityRuleDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<SecurityRuleDto> setRuleEmail(String id, bool sendAlertEmail) async {
    try {
      final response = await _apiClient.put(
        Endpoints.setMonitoringRuleEmail(id),
        data: {'send_alert_email': sendAlertEmail},
      );
      _assertSuccess(response);
      return SecurityRuleDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<void> deleteRule(String id) async {
    try {
      final response = await _apiClient.delete(
        Endpoints.deleteMonitoringRule(id),
      );
      _assertSuccess(response);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<InfraStatusDto> getInfraStatus() async {
    try {
      final response = await _apiClient.get(Endpoints.infraStatus);
      _assertSuccess(response);
      return InfraStatusDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<List<AuditEventDto>> listAuditEvents({
    String? eventType,
    String? resourceType,
    String? actorId,
    int limit = 50,
  }) async {
    try {
      final query = <String, dynamic>{'page_size': limit};
      if (eventType != null && eventType.isNotEmpty) query['event_type'] = eventType;
      if (resourceType != null && resourceType.isNotEmpty) query['resource_type'] = resourceType;
      if (actorId != null && actorId.isNotEmpty) query['actor_id'] = actorId;

      final response = await _apiClient.get(
        Endpoints.auditEvents,
        queryParameters: query,
      );
      _assertSuccess(response);
      return _readList(
        response.data,
        endpoint: Endpoints.auditEvents,
        fromJson: AuditEventDto.fromJson,
      );
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<AuditChainHeadDto> getChainHead() async {
    try {
      final response = await _apiClient.get(Endpoints.auditChainHead);
      _assertSuccess(response);
      return AuditChainHeadDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<AuditVerifyResultDto> verifyChain() async {
    try {
      final response = await _apiClient.post(Endpoints.auditChainVerify);
      _assertSuccess(response);
      return AuditVerifyResultDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<List<GrantDto>> listGrants() async {
    try {
      final response = await _apiClient.get(
        Endpoints.grants,
        queryParameters: {'page_size': 100},
      );
      _assertSuccess(response);
      return _readList(
        response.data,
        endpoint: Endpoints.grants,
        fromJson: GrantDto.fromJson,
      );
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<GrantDto> revokeGrant(String id, {String? reason}) async {
    try {
      final response = await _apiClient.delete(
        Endpoints.grantById(id),
        data: {if (reason != null && reason.isNotEmpty) 'reason': reason},
      );
      _assertSuccess(response);
      return GrantDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<UserDto> createUser({
    required String email,
    required String role,
    String? id,
  }) async {
    try {
      final response = await _apiClient.post(
        Endpoints.users,
        data: {
          'id': id ?? _generateUuid(),
          'email': email,
          'role': role,
        },
      );
      _assertSuccess(response);
      return UserDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<SecurityRuleDto> createRule({
    required String name,
    String? description,
    required String ruleType,
    int threshold = 5,
    int windowMinutes = 10,
    String action = 'ALERT',
    bool sendAlertEmail = true,
  }) async {
    try {
      final response = await _apiClient.post(
        Endpoints.monitoringRules,
        data: {
          'name': name,
          if (description != null && description.isNotEmpty)
            'description': description,
          'rule_type': ruleType,
          'threshold': threshold,
          'window_minutes': windowMinutes,
          'action': action,
          'send_alert_email': sendAlertEmail,
        },
      );
      _assertSuccess(response);
      return SecurityRuleDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  void _assertSuccess(Response<dynamic> response) {
    final status = response.statusCode ?? 0;
    if (status < 200 || status >= 300) {
      final correlationId = response.headers.value('x-correlation-id');
      final message = extractErrorMessage(response.data);
      throw appErrorFromStatus(status,
          message: message, correlationId: correlationId);
    }
  }
}

List<T> _readList<T>(
  dynamic data, {
  required String endpoint,
  required T Function(Map<String, dynamic> json) fromJson,
}) {
  final list = safeExtractList(data);
  return list.map((item) {
    if (item is! Map<String, dynamic>) {
      throw UnknownError(message: 'Unexpected item format from $endpoint.');
    }
    return fromJson(item);
  }).toList();
}

String _generateUuid() {
  final random = Random.secure();
  final values = List<int>.generate(16, (i) => random.nextInt(256));
  values[6] = (values[6] & 0x0f) | 0x40;
  values[8] = (values[8] & 0x3f) | 0x80;
  final hex = values.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20, 32)}';
}

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  final apiClient = ref.read(apiClientProvider);
  return AdminRepository(apiClient: apiClient);
});
