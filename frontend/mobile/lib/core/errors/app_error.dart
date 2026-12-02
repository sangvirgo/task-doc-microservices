// lib/core/errors/app_error.dart

/// Typed error hierarchy for the C17 mobile application.
/// Never expose raw backend exceptions or stack traces.
sealed class AppError {
  const AppError({required this.message, this.correlationId});

  final String message;
  final String? correlationId;

  @override
  String toString() => 'AppError($runtimeType): $message';
}

/// 401 — Unauthenticated or token expired.
final class AuthError extends AppError {
  const AuthError({required super.message, super.correlationId});
}

/// 403 — Permission denied; show access-denied message, do not retry.
final class ForbiddenError extends AppError {
  const ForbiddenError({required super.message, super.correlationId});
}

/// 404 — Resource not found.
final class NotFoundError extends AppError {
  const NotFoundError({required super.message, super.correlationId});
}

/// 409 — Lifecycle conflict, duplicate, or invalid transition.
final class ConflictError extends AppError {
  const ConflictError({required super.message, super.correlationId});
}

/// 400 — Validation or bad request.
final class ValidationError extends AppError {
  const ValidationError({
    required super.message,
    super.correlationId,
    this.fieldErrors,
  });

  final Map<String, List<String>>? fieldErrors;
}

/// 413 — Upload file too large.
final class FileTooLargeError extends AppError {
  const FileTooLargeError({required super.message, super.correlationId});
}

/// 415 — Unsupported MIME type.
final class UnsupportedMimeError extends AppError {
  const UnsupportedMimeError({required super.message, super.correlationId});
}

/// 429 — Rate limit exceeded.
final class RateLimitError extends AppError {
  const RateLimitError({required super.message, super.correlationId});
}

/// 503 / 5xx — Backend or dependency unavailable.
final class ServerError extends AppError {
  const ServerError({required super.message, super.correlationId});
}

/// Network connectivity error.
final class NetworkError extends AppError {
  const NetworkError({required super.message, super.correlationId});
}

/// Upload-specific error.
final class UploadError extends AppError {
  const UploadError({required super.message, super.correlationId});
}

/// Download-specific error.
final class DownloadError extends AppError {
  const DownloadError({required super.message, super.correlationId});
}

/// Unknown / unclassified error.
final class UnknownError extends AppError {
  const UnknownError({required super.message, super.correlationId});
}

/// Safely extracts human-friendly error message from any backend JSON response.
/// Handles String messages, List of validation messages, or error objects from NestJS / Express.
String extractErrorMessage(dynamic body, {String fallback = 'Request failed'}) {
  if (body == null) return fallback;
  if (body is String && body.trim().isNotEmpty) return body.trim();
  if (body is Map) {
    final msg = body['message'];
    if (msg is String && msg.trim().isNotEmpty) return msg.trim();
    if (msg is List && msg.isNotEmpty) {
      final items = msg.map((item) {
        if (item is Map) {
          final issueMsg = item['message']?.toString();
          final path = item['path'];
          if (issueMsg != null && issueMsg.isNotEmpty) {
            if (path is List && path.isNotEmpty) {
              return '${path.last}: $issueMsg';
            }
            return issueMsg;
          }
        }
        return item.toString();
      }).where((s) => s.isNotEmpty).toList();
      if (items.isNotEmpty) return items.join('\n');
    }
    final err = body['error'];
    if (err is String && err.trim().isNotEmpty) return err.trim();
  }
  return fallback;
}

/// Maps an HTTP status code to the corresponding [AppError] subtype.
AppError appErrorFromStatus(
  int statusCode, {
  required String message,
  String? correlationId,
}) {
  return switch (statusCode) {
    400 => ValidationError(message: message, correlationId: correlationId),
    401 => AuthError(message: message, correlationId: correlationId),
    403 => ForbiddenError(message: message, correlationId: correlationId),
    404 => NotFoundError(message: message, correlationId: correlationId),
    409 => ConflictError(message: message, correlationId: correlationId),
    413 => FileTooLargeError(message: message, correlationId: correlationId),
    415 => UnsupportedMimeError(message: message, correlationId: correlationId),
    429 => RateLimitError(message: message, correlationId: correlationId),
    >= 500 => ServerError(message: message, correlationId: correlationId),
    _ => UnknownError(message: message, correlationId: correlationId),
  };
}

/// Human-readable message for each error type shown in the UI.
String errorDisplayMessage(AppError error) {
  return switch (error) {
    AuthError() => error.message.isNotEmpty && error.message != 'Request failed'
        ? error.message
        : 'Thông tin đăng nhập không hợp lệ hoặc phiên làm việc đã hết hạn.',
    ForbiddenError() => error.message.isNotEmpty && error.message != 'Request failed'
        ? error.message
        : 'Truy cập bị từ chối.',
    NotFoundError() => error.message.isNotEmpty && error.message != 'Request failed'
        ? error.message
        : 'Không tìm thấy tài nguyên.',
    ConflictError() => error.message,
    ValidationError() => error.message,
    FileTooLargeError() => 'Tệp quá lớn để tải lên.',
    UnsupportedMimeError() => 'Loại tệp này không được hỗ trợ.',
    RateLimitError() => 'Quá nhiều yêu cầu. Vui lòng thử lại sau.',
    ServerError() => error.message.isNotEmpty && error.message != 'Request failed'
        ? error.message
        : 'Dịch vụ tạm thời không khả dụng. Vui lòng thử lại.',
    NetworkError() => 'Không có kết nối mạng. Vui lòng kiểm tra lại kết nối và thử lại.',
    UploadError() => 'Tải lên thất bại. ${error.message}',
    DownloadError() => 'Tải xuống thất bại. ${error.message}',
    UnknownError() => error.message.isNotEmpty
        ? error.message
        : 'Đã xảy ra lỗi không mong muốn.',
  };
}
