// lib/core/api/api_client.dart

import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_provider.dart';
import '../auth/token_storage.dart';
import '../config/app_config.dart';
import '../errors/app_error.dart';

/// Centralised Dio-based HTTP client for the C17 API Gateway.
///
/// Rules enforced here:
/// - Every authenticated request carries `Authorization: Bearer <access_token>`
/// - Auto-refresh on 401 — one retry per failed request
/// - Never sends `x-user-id`, `x-user-role`, or `x-user-capabilities`
/// - Preserves `x-correlation-id` from error responses for debugging
/// - All errors are mapped to typed [AppError] instances
class ApiClient {
  ApiClient({
    required TokenStorage tokenStorage,
    VoidCallback? onSessionExpired,
  })  : _tokenStorage = tokenStorage,
        _onSessionExpired = onSessionExpired {
    _dio = _buildDio();
    _attachInterceptors();
  }

  final TokenStorage _tokenStorage;
  final VoidCallback? _onSessionExpired;
  late final Dio _dio;

  // ── Build ──────────────────────────────────────────────────────────────────

  Dio _buildDio() {
    final dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.baseUrl,
        connectTimeout:
            const Duration(milliseconds: AppConfig.connectTimeoutMs),
        receiveTimeout:
            const Duration(milliseconds: AppConfig.receiveTimeoutMs),
        sendTimeout: const Duration(milliseconds: AppConfig.sendTimeoutMs),
        headers: {
          'content-type': 'application/json',
          'accept': 'application/json',
        },
        validateStatus: (_) => true, // We handle all status codes manually
      ),
    );

    // Allow self-signed certs in debug only on native I/O platforms
    if (kDebugMode && !kIsWeb) {
      dio.httpClientAdapter = IOHttpClientAdapter(
        createHttpClient: () {
          final client = HttpClient();
          client.badCertificateCallback = (_, __, ___) => true;
          return client;
        },
      );
    }

    return dio;
  }

  void _attachInterceptors() {
    _dio.interceptors.addAll([
      _AuthInterceptor(_tokenStorage, _dio, _onSessionExpired),
      _ErrorInterceptor(),
      if (kDebugMode) LogInterceptor(requestBody: false, responseBody: false),
    ]);
  }

  // ── Public request helpers ─────────────────────────────────────────────────

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) =>
      _dio.get<T>(
        path,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
      );

  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
  }) =>
      _dio.post<T>(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
      );

  Future<Response<T>> put<T>(
    String path, {
    Object? data,
    Options? options,
    CancelToken? cancelToken,
  }) =>
      _dio.put<T>(path, data: data, options: options, cancelToken: cancelToken);

  Future<Response<T>> patch<T>(
    String path, {
    Object? data,
    Options? options,
    CancelToken? cancelToken,
  }) =>
      _dio.patch<T>(path, data: data, options: options, cancelToken: cancelToken);

  Future<Response<T>> delete<T>(
    String path, {
    Object? data,
    Options? options,
    CancelToken? cancelToken,
  }) =>
      _dio.delete<T>(
        path,
        data: data,
        options: options,
        cancelToken: cancelToken,
      );

  Future<Response<dynamic>> download(
    String path,
    String savePath, {
    Object? data,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) =>
      _dio.download(
        path,
        savePath,
        data: data,
        options: options,
        cancelToken: cancelToken,
        onReceiveProgress: onReceiveProgress,
      );
}

// ── Auth Interceptor ────────────────────────────────────────────────────────

class _AuthInterceptor extends Interceptor {
  _AuthInterceptor(this._tokenStorage, this._dio, this._onSessionExpired);

  final TokenStorage _tokenStorage;
  final Dio _dio;
  final VoidCallback? _onSessionExpired;

  // Shared completer to queue concurrent token refreshes
  Completer<bool>? _refreshCompleter;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Never send trusted internal identity headers
    options.headers.remove('x-user-id');
    options.headers.remove('x-user-role');
    options.headers.remove('x-user-capabilities');

    final token = await _tokenStorage.getAccessToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onResponse(
    Response response,
    ResponseInterceptorHandler handler,
  ) async {
    final statusCode = response.statusCode ?? 0;

    if (statusCode == 401) {
      bool refreshed = false;
      if (_refreshCompleter != null) {
        // Another request is already refreshing, await its result
        refreshed = await _refreshCompleter!.future;
      } else {
        // Start the refresh process
        final completer = Completer<bool>();
        _refreshCompleter = completer;
        try {
          refreshed = await _tryRefresh();
          completer.complete(refreshed);
        } catch (e) {
          completer.complete(false);
        } finally {
          _refreshCompleter = null;
        }
      }

      if (refreshed) {
        // Retry original request with the new access token
        final newToken = await _tokenStorage.getAccessToken();
        final opts = response.requestOptions;
        opts.headers['Authorization'] = 'Bearer $newToken';
        final retryResponse = await _dio.fetch(opts);
        handler.resolve(retryResponse);
        return;
      } else {
        // Refresh failed - trigger session expiration callback to log out
        _onSessionExpired?.call();
      }
    }

    handler.next(response);
  }

  /// Refreshes access token using a clean, isolated Dio instance.
  /// This prevents triggering interceptor logic or causing recursion deadlocks.
  Future<bool> _tryRefresh() async {
    final refreshToken = await _tokenStorage.getRefreshToken();
    if (refreshToken == null) return false;

    try {
      final refreshDio = Dio(
        BaseOptions(
          baseUrl: AppConfig.baseUrl,
          connectTimeout:
              const Duration(milliseconds: AppConfig.connectTimeoutMs),
          receiveTimeout:
              const Duration(milliseconds: AppConfig.receiveTimeoutMs),
          headers: {
            'content-type': 'application/json',
            'accept': 'application/json',
          },
        ),
      );

      // Support self-signed certs in debug mode on native platforms
      if (kDebugMode && !kIsWeb) {
        refreshDio.httpClientAdapter = IOHttpClientAdapter(
          createHttpClient: () {
            final client = HttpClient();
            client.badCertificateCallback = (_, __, ___) => true;
            return client;
          },
        );
      }

      final response = await refreshDio.post(
        '/api/auth/refresh',
        data: {'refresh_token': refreshToken},
      );

      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        await _tokenStorage.saveTokens(
          accessToken: data['access_token'] as String,
          refreshToken: data['refresh_token'] as String,
        );
        return true;
      }
    } catch (_) {
      // Refresh failed
    }

    await _tokenStorage.clearTokens();
    return false;
  }
}

// ── Error Interceptor ───────────────────────────────────────────────────────

class _ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    AppError appError;
    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.connectionError) {
      appError = const NetworkError(message: 'Connection failed');
    } else if (err.response != null) {
      final statusCode = err.response!.statusCode ?? 0;
      final correlationId =
          err.response?.headers.value('x-correlation-id');
      final body = err.response?.data;
      final message = extractErrorMessage(body, fallback: err.message ?? 'Request failed');
      appError =
          appErrorFromStatus(statusCode, message: message, correlationId: correlationId);
    } else {
      appError = UnknownError(message: err.message ?? 'Unknown error');
    }

    // Wrap in DioException with AppError as extra so repositories can unwrap it
    handler.next(
      err.copyWith(
        error: appError,
        message: appError.message,
      ),
    );
  }
}

// ── Helper to unwrap AppError from DioException ────────────────────────────

/// Converts a [DioException] or any exception into a typed [AppError].
AppError dioToAppError(Object error) {
  if (error is DioException) {
    if (error.error is AppError) return error.error as AppError;
    final statusCode = error.response?.statusCode ?? 0;
    final correlationId = error.response?.headers.value('x-correlation-id');
    final body = error.response?.data;
    final message = extractErrorMessage(body, fallback: error.message ?? 'Request failed');
    if (statusCode > 0) {
      return appErrorFromStatus(statusCode,
          message: message, correlationId: correlationId);
    }
    return NetworkError(message: message);
  }
  return UnknownError(message: error.toString());
}

// ── Riverpod shared ApiClient Provider ──────────────────────────────────────

/// Provides a single shared [ApiClient] instance across all repositories.
final apiClientProvider = Provider<ApiClient>((ref) {
  final storage = ref.read(tokenStorageProvider);
  return ApiClient(
    tokenStorage: storage,
    onSessionExpired: () {
      ref.read(authProvider.notifier).onSessionExpired();
    },
  );
});

// ── List Extraction Helper ──────────────────────────────────────────────────

/// Safely extracts a raw [List] from either standard list or paginated list responses.
List<dynamic> safeExtractList(dynamic data) {
  if (data is List) return data;
  if (data is Map<String, dynamic> && data['items'] is List) {
    return data['items'] as List<dynamic>;
  }
  return [];
}
