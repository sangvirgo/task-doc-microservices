// lib/features/records/records_repository.dart

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/endpoints.dart';
import '../../core/errors/app_error.dart';
import '../../core/models/record_model.dart';

class RecordsRepository {
  const RecordsRepository({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<List<RecordDto>> listRecords({
    String? creatorId,
    String? status,
  }) async {
    try {
      final response = await _apiClient.get(
        Endpoints.records,
        queryParameters: {
          'page_size': 100,
          if (creatorId != null) 'creator_id': creatorId,
          if (status != null) 'status': status,
        },
      );
      _assertSuccess(response);
      final list = safeExtractList(response.data);
      return list
          .map((e) => RecordDto.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<List<TransferPackageDto>> listTransferPackages({
    String? status,
    String? submitterId,
  }) async {
    try {
      final response = await _apiClient.get(
        Endpoints.transferPackages,
        queryParameters: {
          'page_size': 100,
          if (status != null) 'status': status,
          if (submitterId != null) 'submitter_id': submitterId,
        },
      );
      _assertSuccess(response);
      final list = safeExtractList(response.data);
      return list
          .map((e) =>
              TransferPackageDto.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<RecordDto> createRecord({required String title, String? description}) async {
    try {
      final response = await _apiClient.post(
        Endpoints.records,
        data: {
          'title': title,
          if (description != null && description.isNotEmpty) 'description': description,
        },
      );
      _assertSuccess(response);
      return RecordDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<RecordDto> getRecord(String id) async {
    try {
      final response = await _apiClient.get(Endpoints.recordById(id));
      _assertSuccess(response);
      return RecordDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<RecordEntryDto> addDocumentToRecord({
    required String recordId,
    required String documentId,
    required String documentVersionId,
  }) async {
    try {
      final response = await _apiClient.post(
        Endpoints.recordEntries(recordId),
        data: {
          'document_id': documentId,
          'document_version_id': documentVersionId,
        },
      );
      _assertSuccess(response);
      return RecordEntryDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<RecordDto> sealRecord(String id) async {
    try {
      final response = await _apiClient.post(Endpoints.sealRecord(id));
      _assertSuccess(response);
      return RecordDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<TransferPackageDto> createTransferPackage(String recordId) async {
    try {
      final response = await _apiClient.post(
        Endpoints.transferPackages,
        data: {'record_id': recordId},
      );
      _assertSuccess(response);
      return TransferPackageDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<TransferPackageDto> getPackage(String id) async {
    try {
      final response = await _apiClient.get(Endpoints.transferPackageById(id));
      _assertSuccess(response);
      return TransferPackageDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<TransferPackageDto> submitPackage(String id) async {
    try {
      final response = await _apiClient.post(Endpoints.submitPackage(id));
      _assertSuccess(response);
      return TransferPackageDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<TransferPackageDto> receivePackage(String id) async {
    try {
      final response = await _apiClient.post(Endpoints.receivePackage(id));
      _assertSuccess(response);
      return TransferPackageDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<TransferPackageDto> acceptPackage(String id) async {
    try {
      final response = await _apiClient.post(Endpoints.acceptPackage(id));
      _assertSuccess(response);
      return TransferPackageDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<TransferPackageDto> rejectPackage(String id, String reason) async {
    try {
      final response = await _apiClient.post(
        Endpoints.rejectPackage(id),
        data: {'rejection_reason': reason},
      );
      _assertSuccess(response);
      return TransferPackageDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<TransferPackageDto> archivePackage(String id) async {
    try {
      final response = await _apiClient.post(Endpoints.archivePackage(id));
      _assertSuccess(response);
      return TransferPackageDto.fromJson(response.data as Map<String, dynamic>);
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

final recordsRepositoryProvider = Provider<RecordsRepository>((ref) {
  final apiClient = ref.read(apiClientProvider);
  return RecordsRepository(apiClient: apiClient);
});
