// lib/features/audit/audit_repository.dart

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/endpoints.dart';
import '../../core/errors/app_error.dart';
import '../admin/admin_models.dart';

class AuditRepository {
  const AuditRepository({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<List<AuditEventDto>> listEvents({
    String? eventType,
    String? resourceType,
    String? actorId,
    int page = 1,
    int pageSize = 50,
    int? limit,
  }) async {
    try {
      final query = <String, dynamic>{
        'page': page,
        'page_size': limit ?? pageSize,
      };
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

final auditRepositoryProvider = Provider<AuditRepository>((ref) {
  final apiClient = ref.read(apiClientProvider);
  return AuditRepository(apiClient: apiClient);
});
