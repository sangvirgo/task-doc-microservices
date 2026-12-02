// lib/features/notifications/notifications_repository.dart

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/endpoints.dart';
import '../../core/errors/app_error.dart';
import '../../core/models/notification_model.dart';

class NotificationsRepository {
  const NotificationsRepository({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<List<NotificationDto>> listNotifications({
    required String recipientId,
    bool unreadOnly = false,
  }) async {
    try {
      final response = await _apiClient.get(
        Endpoints.notifications,
        queryParameters: {
          'recipient_id': recipientId,
          if (unreadOnly) 'unread_only': 'true',
          'page_size': 100,
        },
      );
      _assertSuccess(response);
      final list = safeExtractList(response.data);
      return list
          .map((e) =>
              NotificationDto.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<NotificationDto> markRead(String notificationId) async {
    try {
      final response = await _apiClient.post(
        Endpoints.markNotificationRead(notificationId),
      );
      _assertSuccess(response);
      return NotificationDto.fromJson(
          response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<int> markAllRead(String recipientId) async {
    try {
      final response = await _apiClient.post(
        Endpoints.markAllNotificationsRead,
        data: {'recipient_id': recipientId},
      );
      _assertSuccess(response);
      final data = response.data as Map<String, dynamic>;
      return (data['count'] as num?)?.toInt() ?? 0;
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<NotificationPreferenceDto> getPreferences(String userId) async {
    try {
      final response = await _apiClient.get(
        Endpoints.notificationPreferences(userId),
      );
      _assertSuccess(response);
      return NotificationPreferenceDto.fromJson(
          response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<NotificationPreferenceDto> updatePreferences(
    String userId, {
    bool? emailEnabled,
    bool? inAppEnabled,
  }) async {
    try {
      final response = await _apiClient.put(
        Endpoints.notificationPreferences(userId),
        data: {
          if (emailEnabled != null) 'email_enabled': emailEnabled,
          if (inAppEnabled != null) 'in_app_enabled': inAppEnabled,
        },
      );
      _assertSuccess(response);
      return NotificationPreferenceDto.fromJson(
          response.data as Map<String, dynamic>);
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

final notificationsRepositoryProvider =
    Provider<NotificationsRepository>((ref) {
  final apiClient = ref.read(apiClientProvider);
  return NotificationsRepository(apiClient: apiClient);
});
