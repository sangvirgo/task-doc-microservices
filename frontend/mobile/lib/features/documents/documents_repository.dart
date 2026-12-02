// lib/features/documents/documents_repository.dart

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/endpoints.dart';
import '../../core/errors/app_error.dart';
import '../../core/models/document_model.dart';

class DocumentsRepository {
  const DocumentsRepository({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  // ── List ───────────────────────────────────────────────────────────────────

  Future<List<DocumentDto>> listDocuments({
    String? ownerId,
    String? creatorId,
    String? status,
  }) async {
    try {
      final response = await _apiClient.get(
        Endpoints.documents,
        queryParameters: {
          'page_size': 100,
          if (ownerId != null) 'owner_id': ownerId,
          if (creatorId != null) 'creator_id': creatorId,
          if (status != null) 'status': status,
        },
      );
      _assertSuccess(response);
      final list = safeExtractList(response.data);
      return list
          .map((e) => DocumentDto.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  // ── Detail ─────────────────────────────────────────────────────────────────

  Future<DocumentDto> getDocument(String id) async {
    try {
      final response = await _apiClient.get(Endpoints.documentById(id));
      _assertSuccess(response);
      return DocumentDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  // ── Versions ───────────────────────────────────────────────────────────────

  Future<List<DocumentVersionDto>> listVersions(String documentId) async {
    try {
      final response =
          await _apiClient.get(Endpoints.documentVersions(documentId));
      _assertSuccess(response);
      final list = safeExtractList(response.data);
      return list
          .map((e) =>
              DocumentVersionDto.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  // ── Upload ─────────────────────────────────────────────────────────────────

  Future<({DocumentDto document, DocumentVersionDto version})> uploadDocument({
    required File file,
    required UploadDocumentRequest request,
    ProgressCallback? onProgress,
    CancelToken? cancelToken,
  }) async {
    try {
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          file.path,
          filename: file.path.split(Platform.pathSeparator).last,
        ),
        ...request.toFormFields(),
      });

      final response = await _apiClient.post(
        Endpoints.documentUpload,
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
        onSendProgress: onProgress,
        cancelToken: cancelToken,
      );
      _assertSuccess(response);
      final body = response.data as Map<String, dynamic>;
      return (
        document:
            DocumentDto.fromJson(body['document'] as Map<String, dynamic>),
        version: DocumentVersionDto.fromJson(
            body['version'] as Map<String, dynamic>),
      );
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  // ── Secure Download (2-step ticket flow) ───────────────────────────────────

  /// Step 1: Request a download ticket.
  Future<DownloadTicketDto> requestDownloadTicket(
    String documentId, {
    required String taskId,
    int version = 1,
    int expiresInSeconds = 3600,
  }) async {
    try {
      final response = await _apiClient.post(
        Endpoints.documentDownloadTicket(documentId),
        data: {
          'task_id': taskId,
          'version': version,
          'expires_in_seconds': expiresInSeconds,
        },
      );
      _assertSuccess(response);
      return DownloadTicketDto.fromJson(
          response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  /// Step 2: Redeem the ticket — saves file to [savePath].
  /// Never retries — ticket is single-use.
  Future<void> redeemDownloadTicket({
    required String documentId,
    required int version,
    required String ticketId,
    required String savePath,
    ProgressCallback? onProgress,
    CancelToken? cancelToken,
  }) async {
    try {
      await _apiClient.download(
        Endpoints.documentRedeem(documentId, version),
        savePath,
        data: {'ticket_id': ticketId},
        options: Options(method: 'POST'),
        onReceiveProgress: onProgress,
        cancelToken: cancelToken,
      );
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<PreviewSessionDto> createPreviewSession(
    String documentId, {
    required int version,
    String? taskId,
  }) async {
    try {
      final response = await _apiClient.post(
        Endpoints.documentPreviewSession(documentId, version),
        data: {
          if (taskId != null) 'task_id': taskId,
        },
      );
      _assertSuccess(response);
      return PreviewSessionDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<void> getPreviewPage({
    required String documentId,
    required int version,
    required String sessionId,
    required int page,
    required String savePath,
  }) async {
    try {
      await _apiClient.download(
        Endpoints.documentPreviewPage(documentId, version, sessionId, page),
        savePath,
        options: Options(method: 'GET'),
      );
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<void> revokePreviewSession(
    String documentId, {
    required int version,
    required String sessionId,
  }) async {
    try {
      final response = await _apiClient.post(
        Endpoints.documentRevokePreviewSession(documentId, version, sessionId),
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

final documentsRepositoryProvider = Provider<DocumentsRepository>((ref) {
  final apiClient = ref.read(apiClientProvider);
  return DocumentsRepository(apiClient: apiClient);
});
