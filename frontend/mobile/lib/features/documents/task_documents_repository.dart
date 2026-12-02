import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/endpoints.dart';
import '../../core/errors/app_error.dart';
import '../../core/models/task_document_model.dart';

class TaskDocumentsRepository {
  const TaskDocumentsRepository({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<List<TaskDocumentDto>> listTaskDocuments(String taskId) async {
    try {
      final response = await _apiClient.get(
        Endpoints.taskDocuments(taskId),
        queryParameters: {'page_size': 100},
      );
      _assertSuccess(response);
      final list = safeExtractList(response.data);
      return list
          .map((e) => TaskDocumentDto.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<void> attachDocument(
    String taskId, {
    required String documentId,
    required List<Map<String, dynamic>> grants,
  }) async {
    try {
      final response = await _apiClient.post(
        Endpoints.taskDocuments(taskId),
        data: {
          'document_id': documentId,
          'grants': grants,
        },
      );
      _assertSuccess(response);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<void> detachDocument(String taskId, String documentId) async {
    try {
      final response = await _apiClient.delete(
        '${Endpoints.taskDocuments(taskId)}/$documentId',
      );
      _assertSuccess(response);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<List<dynamic>> listGrants(String taskId, String documentId) async {
    try {
      final response = await _apiClient.get(
        Endpoints.taskDocumentGrants(taskId, documentId),
        queryParameters: {'page_size': 100},
      );
      _assertSuccess(response);
      return safeExtractList(response.data);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<void> addGrant(
    String taskId,
    String documentId, {
    required String actorId,
    required List<String> permissions,
    required String expiresAt,
  }) async {
    try {
      final response = await _apiClient.post(
        Endpoints.taskDocumentGrants(taskId, documentId),
        data: {
          'actor_id': actorId,
          'permissions': permissions,
          'expires_at': expiresAt,
        },
      );
      _assertSuccess(response);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<void> updateGrant(
    String taskId,
    String documentId,
    String grantId, {
    List<String>? permissions,
    String? expiresAt,
  }) async {
    try {
      final response = await _apiClient.patch(
        '${Endpoints.taskDocumentGrants(taskId, documentId)}/$grantId',
        data: {
          if (permissions != null) 'permissions': permissions,
          if (expiresAt != null) 'expires_at': expiresAt,
        },
      );
      _assertSuccess(response);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<void> revokeGrant(
    String taskId,
    String documentId,
    String grantId, {
    String? reason,
  }) async {
    try {
      final response = await _apiClient.delete(
        '${Endpoints.taskDocumentGrants(taskId, documentId)}/$grantId',
        data: {
          if (reason != null) 'reason': reason,
        },
      );
      _assertSuccess(response);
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

final taskDocumentsRepositoryProvider = Provider<TaskDocumentsRepository>((ref) {
  final apiClient = ref.read(apiClientProvider);
  return TaskDocumentsRepository(apiClient: apiClient);
});
