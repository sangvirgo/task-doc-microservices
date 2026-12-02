// lib/features/records/retention_disposal_repository.dart

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/endpoints.dart';
import '../../core/errors/app_error.dart';
import '../../core/models/record_model.dart';

class RetentionDisposalRepository {
  const RetentionDisposalRepository({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<Map<String, dynamic>> checkEligibility() async {
    try {
      final response = await _apiClient.post(Endpoints.checkEligibility);
      _assertSuccess(response);
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<DisposalApprovalDto> approveDisposal({
    required String documentId,
    required String reason,
  }) async {
    try {
      final response = await _apiClient.post(
        Endpoints.approveDisposal,
        data: {
          'document_id': documentId,
          'reason': reason,
        },
      );
      _assertSuccess(response);
      return DisposalApprovalDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<Map<String, dynamic>> executeDisposal({
    required String documentId,
  }) async {
    try {
      final response = await _apiClient.post(
        Endpoints.executeDisposal,
        data: {
          'document_id': documentId,
        },
      );
      _assertSuccess(response);
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<RetentionHoldDto> placeHold({
    required String documentId,
    required String reason,
  }) async {
    try {
      final response = await _apiClient.post(
        Endpoints.holds,
        data: {
          'document_id': documentId,
          'reason': reason,
        },
      );
      _assertSuccess(response);
      return RetentionHoldDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<Map<String, dynamic>> releaseHold(String holdId) async {
    try {
      final response = await _apiClient.post(Endpoints.releaseHold(holdId));
      _assertSuccess(response);
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<List<RetentionHoldDto>> listHolds({
    String? documentId,
    bool? released,
  }) async {
    try {
      final response = await _apiClient.get(
        Endpoints.holds,
        queryParameters: {
          'page_size': 100,
          if (documentId != null) 'document_id': documentId,
          if (released != null) 'released': released.toString(),
        },
      );
      _assertSuccess(response);
      final list = safeExtractList(response.data);
      return list
          .map((e) => RetentionHoldDto.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<List<DisposalApprovalDto>> listDisposalApprovals({
    String? documentId,
  }) async {
    try {
      final response = await _apiClient.get(
        Endpoints.disposalApprovals,
        queryParameters: {
          'page_size': 100,
          if (documentId != null) 'document_id': documentId,
        },
      );
      _assertSuccess(response);
      final list = safeExtractList(response.data);
      return list
          .map((e) => DisposalApprovalDto.fromJson(e as Map<String, dynamic>))
          .toList();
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

final retentionDisposalRepositoryProvider = Provider<RetentionDisposalRepository>((ref) {
  final apiClient = ref.read(apiClientProvider);
  return RetentionDisposalRepository(apiClient: apiClient);
});
