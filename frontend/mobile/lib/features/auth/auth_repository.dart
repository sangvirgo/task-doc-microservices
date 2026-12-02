// lib/features/auth/auth_repository.dart

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/endpoints.dart';
import '../../core/auth/token_storage.dart';
import '../../core/auth/task_submission_storage.dart';
import '../../core/errors/app_error.dart';
import '../../core/models/auth_models.dart';

class AuthRepository {
  const AuthRepository({
    required ApiClient apiClient,
    required TokenStorage tokenStorage,
    required TaskSubmissionStorage taskSubmissionStorage,
  })  : _apiClient = apiClient,
        _tokenStorage = tokenStorage,
        _taskSubmissionStorage = taskSubmissionStorage;

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;
  final TaskSubmissionStorage _taskSubmissionStorage;

  Future<AuthTokenPair> login(LoginRequest request) async {
    try {
      final response = await _apiClient.post(
        Endpoints.login,
        data: request.toJson(),
      );
      _assertSuccess(response);
      return AuthTokenPair.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<RegisterResponse> register(RegisterRequest request) async {
    try {
      final response = await _apiClient.post(
        Endpoints.register,
        data: request.toJson(),
      );
      _assertSuccess(response);
      return RegisterResponse.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<bool> verifyEmail(String email, String code) async {
    try {
      final response = await _apiClient.post(
        Endpoints.verifyEmail,
        data: VerifyEmailRequest(email: email, code: code).toJson(),
      );
      _assertSuccess(response);
      final data = response.data as Map<String, dynamic>;
      return (data['verified'] as bool?) ?? false;
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<bool> resendOtp(String email) async {
    try {
      final response = await _apiClient.post(
        Endpoints.resendOtp,
        data: ResendOtpRequest(email: email).toJson(),
      );
      _assertSuccess(response);
      final data = response.data as Map<String, dynamic>;
      return (data['sent'] as bool?) ?? false;
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<void> logout() async {
    final refreshToken = await _tokenStorage.getRefreshToken();
    if (refreshToken != null) {
      try {
        await _apiClient.post(
          Endpoints.logout,
          data: {'refresh_token': refreshToken},
        );
      } catch (_) {
        // Proceed with local cleanup even if server call fails
      }
    }
    await _tokenStorage.clearTokens();
    await _taskSubmissionStorage.clearAll();
  }

  void _assertSuccess(Response response) {
    final status = response.statusCode ?? 0;
    if (status < 200 || status >= 300) {
      final correlationId = response.headers.value('x-correlation-id');
      final message = extractErrorMessage(response.data);
      throw appErrorFromStatus(status,
          message: message, correlationId: correlationId);
    }
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final apiClient = ref.read(apiClientProvider);
  final storage = ref.read(tokenStorageProvider);
  final taskSubmissionStorage = ref.read(taskSubmissionStorageProvider);
  return AuthRepository(
    apiClient: apiClient,
    tokenStorage: storage,
    taskSubmissionStorage: taskSubmissionStorage,
  );
});
