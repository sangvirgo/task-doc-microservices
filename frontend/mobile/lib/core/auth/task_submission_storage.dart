import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stores the last known submission ID per task so a later review action can
/// target the correct backend endpoint without guessing.
class TaskSubmissionStorage {
  TaskSubmissionStorage()
      : _storage = const FlutterSecureStorage(
          aOptions: AndroidOptions(encryptedSharedPreferences: true),
          iOptions: IOSOptions(
            accessibility: KeychainAccessibility.first_unlock_this_device,
          ),
        );

  final FlutterSecureStorage _storage;

  String _keyForTask(String taskId) => 'c17_task_submission_$taskId';

  Future<void> saveSubmissionId({
    required String taskId,
    required String submissionId,
  }) async {
    await _storage.write(key: _keyForTask(taskId), value: submissionId);
  }

  Future<String?> getSubmissionId(String taskId) async {
    return _storage.read(key: _keyForTask(taskId));
  }

  Future<void> clearSubmissionId(String taskId) async {
    await _storage.delete(key: _keyForTask(taskId));
  }

  Future<void> clearAll() async {
    final all = await _storage.readAll();
    final keys = all.keys.where((key) => key.startsWith('c17_task_submission_'));
    for (final key in keys) {
      await _storage.delete(key: key);
    }
  }
}

final taskSubmissionStorageProvider =
    Provider<TaskSubmissionStorage>((ref) => TaskSubmissionStorage());
