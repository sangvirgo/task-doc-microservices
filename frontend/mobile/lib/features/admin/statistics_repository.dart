// lib/features/admin/statistics_repository.dart

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/api/api_client.dart';
import '../../core/api/endpoints.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/errors/app_error.dart';
import '../../core/models/statistics_model.dart';

class StatisticsRepository {
  const StatisticsRepository({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<StatisticsOverviewDto> getOverview({
    String scope = 'ME',
    String? from,
    String? to,
  }) async {
    try {
      final now = DateTime.now().toUtc();
      final defaultTo = DateFormat('yyyy-MM-dd').format(now);
      final defaultFrom = DateFormat('yyyy-MM-dd').format(
        now.subtract(const Duration(days: 30)),
      );

      final response = await _apiClient.get(
        Endpoints.statisticsOverview,
        queryParameters: {
          'scope': scope,
          'from': from ?? defaultFrom,
          'to': to ?? defaultTo,
        },
      );
      _assertSuccess(response);
      return StatisticsOverviewDto.fromJson(
        response.data as Map<String, dynamic>,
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
      throw appErrorFromStatus(
        status,
        message: message,
        correlationId: correlationId,
      );
    }
  }
}

final statisticsRepositoryProvider = Provider<StatisticsRepository>((ref) {
  final apiClient = ref.read(apiClientProvider);
  return StatisticsRepository(apiClient: apiClient);
});

final overviewStatisticsProvider =
    FutureProvider.autoDispose<StatisticsOverviewDto>((ref) async {
  final user = ref.watch(currentUserProvider);
  final scope = (user?.isAdmin == true) ? 'ORGANIZATION' : 'ME';
  return ref.read(statisticsRepositoryProvider).getOverview(
        scope: scope,
      );
});

final organizationStatisticsProvider =
    FutureProvider.autoDispose<StatisticsOverviewDto>((ref) async {
  return ref.read(statisticsRepositoryProvider).getOverview(
        scope: 'ORGANIZATION',
      );
});

