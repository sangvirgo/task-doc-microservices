// lib/features/grants/grants_repository.dart

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/endpoints.dart';
import '../../core/errors/app_error.dart';
import '../../core/models/grant_model.dart';

class GrantsRepository {
  const GrantsRepository({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<List<GrantDto>> listGrants({
    String? actorId,
    String? grantorId,
    String? resourceType,
    String? resourceId,
    String? status,
    String? taskId,
    int page = 1,
    int pageSize = 50,
  }) async {
    try {
      final query = <String, dynamic>{
        'page': page,
        'page_size': pageSize,
      };
      if (actorId != null && actorId.isNotEmpty) query['actor_id'] = actorId;
      if (grantorId != null && grantorId.isNotEmpty) query['grantor_id'] = grantorId;
      if (resourceType != null && resourceType.isNotEmpty) query['resource_type'] = resourceType;
      if (resourceId != null && resourceId.isNotEmpty) query['resource_id'] = resourceId;
      if (status != null && status.isNotEmpty) query['status'] = status;
      if (taskId != null && taskId.isNotEmpty) query['task_id'] = taskId;

      final response = await _apiClient.get(
        Endpoints.grants,
        queryParameters: query,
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

  Future<GrantDto> getGrant(String id) async {
    try {
      final response = await _apiClient.get(Endpoints.grantById(id));
      _assertSuccess(response);
      return GrantDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<GrantDto> delegateGrant(
    String id, {
    required String actorId,
    List<String>? permissions,
  }) async {
    try {
      final payload = <String, dynamic>{'actor_id': actorId};
      if (permissions != null && permissions.isNotEmpty) {
        payload['permissions'] = permissions;
      }

      final response = await _apiClient.post(
        Endpoints.grantDelegate(id),
        data: payload,
      );
      _assertSuccess(response);
      return GrantDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<GrantDto> revokeGrant(String id, {String? reason}) async {
    try {
      final payload = <String, dynamic>{};
      if (reason != null && reason.isNotEmpty) {
        payload['reason'] = reason;
      }

      final response = await _apiClient.delete(
        Endpoints.grantById(id),
        data: payload,
      );
      _assertSuccess(response);
      return GrantDto.fromJson(response.data as Map<String, dynamic>);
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

final grantsRepositoryProvider = Provider<GrantsRepository>((ref) {
  final apiClient = ref.read(apiClientProvider);
  return GrantsRepository(apiClient: apiClient);
});
