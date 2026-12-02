// lib/features/tasks/tasks_repository.dart

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/api/api_client.dart';
import '../../core/api/endpoints.dart';
import '../../core/auth/task_submission_storage.dart';
import '../../core/errors/app_error.dart';
import '../../core/models/task_model.dart';

class TasksRepository {
  const TasksRepository({
    required ApiClient apiClient,
    required TaskSubmissionStorage taskSubmissionStorage,
  })  : _apiClient = apiClient,
        _taskSubmissionStorage = taskSubmissionStorage;

  final ApiClient _apiClient;
  final TaskSubmissionStorage _taskSubmissionStorage;

  // ── Task List ──────────────────────────────────────────────────────────────

  Future<TaskDto> createTask({
    required String title,
    String? description,
    String? deadline,
    String? assigneeId,
    String? reviewerId,
    String? parentTaskId,
  }) async {
    try {
      final response = await _apiClient.post(
        Endpoints.tasks,
        data: {
          'title': title,
          if (description != null && description.isNotEmpty) 'description': description,
          if (deadline != null) 'deadline': deadline,
          if (assigneeId != null && assigneeId.isNotEmpty) 'assignee_id': assigneeId,
          if (reviewerId != null && reviewerId.isNotEmpty) 'reviewer_id': reviewerId,
          if (parentTaskId != null && parentTaskId.isNotEmpty) 'parent_task_id': parentTaskId,
        },
      );
      _assertSuccess(response);
      return TaskDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<List<TaskDto>> listTasks({
    String? creatorId,
    String? assigneeId,
    String? status,
    String? parentTaskId,
  }) async {
    try {
      final response = await _apiClient.get(
        Endpoints.tasks,
        queryParameters: {
          'page_size': 100,
          if (creatorId != null) 'creator_id': creatorId,
          if (assigneeId != null) 'assignee_id': assigneeId,
          if (status != null) 'status': status,
          if (parentTaskId != null) 'parent_task_id': parentTaskId,
        },
      );
      _assertSuccess(response);
      final list = safeExtractList(response.data);
      return list
          .map((e) => TaskDto.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  // ── Task Detail ────────────────────────────────────────────────────────────

  Future<Object> getTask(String id) async {
    try {
      final response = await _apiClient.get(Endpoints.taskById(id));
      _assertSuccess(response);
      final data = response.data as Map<String, dynamic>;
      if (!data.containsKey('id') || !data.containsKey('creator_id')) {
        return AncestorTaskSummaryDto.fromJson(data);
      }
      return TaskDto.fromJson(data);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  // ── Status Transition ──────────────────────────────────────────────────────

  Future<TaskDto> updateStatus(String id, String status,
      {String? reason}) async {
    try {
      final response = await _apiClient.post(
        Endpoints.taskStatus(id),
        data: {
          'status': status,
          if (reason != null) 'reason': reason,
        },
      );
      _assertSuccess(response);
      return TaskDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  // ── Block / Unblock ────────────────────────────────────────────────────────

  Future<TaskDto> blockTask(String id, String reason) async {
    try {
      final response = await _apiClient.post(
        Endpoints.taskBlock(id),
        data: {'reason': reason},
      );
      _assertSuccess(response);
      return TaskDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<TaskDto> unblockTask(String id) async {
    try {
      final response = await _apiClient.post(Endpoints.taskUnblock(id));
      _assertSuccess(response);
      return TaskDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  // ── Comments ───────────────────────────────────────────────────────────────

  Future<List<TaskCommentDto>> listComments(String taskId) async {
    try {
      final response =
          await _apiClient.get(Endpoints.taskComments(taskId));
      _assertSuccess(response);
      final list = safeExtractList(response.data);
      return list
          .map((e) => TaskCommentDto.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<TaskCommentDto> addComment(String taskId, String content) async {
    try {
      final response = await _apiClient.post(
        Endpoints.taskComments(taskId),
        data: {'content': content},
      );
      _assertSuccess(response);
      return TaskCommentDto.fromJson(
          response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  // ── Activity ───────────────────────────────────────────────────────────────

  Future<List<TaskActivityDto>> listActivity(String taskId) async {
    try {
      final response =
          await _apiClient.get(Endpoints.taskActivity(taskId));
      _assertSuccess(response);
      final list = safeExtractList(response.data);
      return list
          .map((e) => TaskActivityDto.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  // ── Participants ───────────────────────────────────────────────────────────

  Future<List<TaskParticipantDto>> listParticipants(String taskId) async {
    try {
      final response =
          await _apiClient.get(Endpoints.taskParticipants(taskId));
      _assertSuccess(response);
      final list = safeExtractList(response.data);
      return list
          .map(
              (e) => TaskParticipantDto.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<void> addParticipant(
    String taskId, {
    required String userId,
    String? role,
  }) async {
    try {
      final response = await _apiClient.post(
        Endpoints.taskParticipants(taskId),
        data: {
          'user_id': userId,
          if (role != null && role.isNotEmpty) 'role': role,
        },
      );
      _assertSuccess(response);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  // ── Assign & Review ────────────────────────────────────────────────────────

  Future<TaskDto> assignTask(String taskId, String assigneeId) async {
    try {
      final response = await _apiClient.post(
        Endpoints.taskAssign(taskId),
        data: {'assignee_id': assigneeId},
      );
      _assertSuccess(response);
      return TaskDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<void> reviewSubmission(
    String submissionId, {
    required String decision,
    String? comment,
  }) async {
    try {
      final response = await _apiClient.post(
        Endpoints.taskReview(submissionId),
        data: {
          'decision': decision,
          if (comment != null && comment.isNotEmpty) 'comment': comment,
        },
      );
      _assertSuccess(response);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<TaskDto> assignReviewer(String taskId, String reviewerId) async {
    try {
      final response = await _apiClient.put(
        Endpoints.taskReviewer(taskId),
        data: {'reviewer_id': reviewerId},
      );
      _assertSuccess(response);
      return TaskDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<TaskDto> updateTask(
    String taskId, {
    String? title,
    String? description,
    String? deadline,
  }) async {
    try {
      final data = <String, dynamic>{};
      if (title != null) data['title'] = title;
      if (description != null) data['description'] = description;
      if (deadline != null) data['deadline'] = deadline;

      final response = await _apiClient.patch(
        Endpoints.taskById(taskId),
        data: data,
      );
      _assertSuccess(response);
      return TaskDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  // ── Submit ─────────────────────────────────────────────────────────────────

  Future<TaskSubmissionDto> submitTask(
      String taskId, String content) async {
    try {
      final response = await _apiClient.post(
        Endpoints.taskSubmit(taskId),
        data: {'content': content},
      );
      _assertSuccess(response);
      final submission = TaskSubmissionDto.fromJson(
          response.data as Map<String, dynamic>);
      await _taskSubmissionStorage.saveSubmissionId(
        taskId: taskId,
        submissionId: submission.id,
      );
      return submission;
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<String?> getCachedSubmissionId(String taskId) {
    return _taskSubmissionStorage.getSubmissionId(taskId);
  }

  Future<void> clearCachedSubmissionId(String taskId) {
    return _taskSubmissionStorage.clearSubmissionId(taskId);
  }

  Future<List<TaskSubmissionDto>> listSubmissions(String taskId) async {
    try {
      final response = await _apiClient.get(
        Endpoints.taskSubmissions(taskId),
        queryParameters: {'page_size': 100},
      );
      _assertSuccess(response);
      final list = safeExtractList(response.data);
      return list
          .map((e) => TaskSubmissionDto.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<TaskSubmissionDto> getSubmission(
      String taskId, String submissionId) async {
    try {
      final response = await _apiClient.get(
        Endpoints.taskSubmissionById(taskId, submissionId),
      );
      _assertSuccess(response);
      return TaskSubmissionDto.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw dioToAppError(e);
    }
  }

  Future<void> reviewTaskSubmission(
    String taskId,
    String submissionId, {
    required String decision,
    String? comment,
  }) async {
    try {
      final response = await _apiClient.post(
        Endpoints.taskSubmissionReview(taskId, submissionId),
        data: {
          'decision': decision,
          if (comment != null && comment.isNotEmpty) 'comment': comment,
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

final tasksRepositoryProvider = Provider<TasksRepository>((ref) {
  final apiClient = ref.read(apiClientProvider);
  final taskSubmissionStorage = ref.read(taskSubmissionStorageProvider);
  return TasksRepository(
    apiClient: apiClient,
    taskSubmissionStorage: taskSubmissionStorage,
  );
});
