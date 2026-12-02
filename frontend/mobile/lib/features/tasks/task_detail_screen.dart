// lib/features/tasks/task_detail_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/errors/app_error.dart';
import '../../core/models/grant_model.dart';
import '../../core/models/task_model.dart';
import '../../core/models/task_document_model.dart';
import '../../core/models/user_model.dart';
import '../../shared/app_theme.dart';
import '../../shared/widgets/app_snackbar.dart';
import '../../shared/widgets/empty_state_widget.dart';
import '../../shared/widgets/error_widget.dart';
import '../../shared/widgets/loading_widget.dart';
import '../../shared/widgets/status_chip.dart';
import '../admin/admin_repository.dart';
import '../../core/models/document_model.dart';
import '../documents/documents_repository.dart';
import '../documents/task_documents_repository.dart';
import 'task_list_screen.dart';
import 'tasks_repository.dart';

// ── Providers ──────────────────────────────────────────────────────────────

final taskDetailProvider = FutureProvider.autoDispose.family<Object, String>(
    (ref, id) => ref.read(tasksRepositoryProvider).getTask(id));

final taskCommentsProvider = FutureProvider.autoDispose.family<List<TaskCommentDto>, String>(
    (ref, id) => ref.read(tasksRepositoryProvider).listComments(id));

final taskActivityProvider =
    FutureProvider.autoDispose.family<List<TaskActivityDto>, String>(
        (ref, id) => ref.read(tasksRepositoryProvider).listActivity(id));

final taskParticipantsProvider =
    FutureProvider.autoDispose.family<List<TaskParticipantDto>, String>(
        (ref, id) => ref.read(tasksRepositoryProvider).listParticipants(id));

final taskDocumentsProvider =
    FutureProvider.autoDispose.family<List<TaskDocumentDto>, String>(
        (ref, id) => ref.read(taskDocumentsRepositoryProvider).listTaskDocuments(id));

final allDocumentsProvider =
    FutureProvider.autoDispose<List<DocumentDto>>((ref) {
  return ref.read(documentsRepositoryProvider).listDocuments();
});

final usersListProvider =
    FutureProvider.autoDispose<List<UserDto>>((ref) async {
  final repo = ref.read(adminRepositoryProvider);
  final currentUser = ref.watch(currentUserProvider);
  if (currentUser?.isAdmin == true) {
    return repo.listUsers();
  } else {
    return repo.listMemberDirectory();
  }
});

// ── Screen ─────────────────────────────────────────────────────────────────

class TaskDetailScreen extends ConsumerStatefulWidget {
  const TaskDetailScreen({super.key, required this.taskId});

  final String taskId;

  @override
  ConsumerState<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends ConsumerState<TaskDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
  }
  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final taskAsync = ref.watch(taskDetailProvider(widget.taskId));

    return Scaffold(
      backgroundColor: AppColors.surfaceDarkest,
      body: taskAsync.when(
        loading: () => const AppLoadingScreen(message: 'Loading task…'),
        error: (err, _) => Scaffold(
          appBar: AppBar(title: const Text('Task Detail')),
          body: AppErrorWidget(
            error: err is AppError
                ? err
                : UnknownError(message: err.toString()),
            onRetry: () => ref.invalidate(taskDetailProvider(widget.taskId)),
          ),
        ),
        data: (task) {
          if (task is AncestorTaskSummaryDto) {
            return _buildAncestorView(task);
          }
          return _buildFullView(task as TaskDto);
        },
      ),
    );
  }

  // ── Ancestor oversight (limited summary) ──────────────────────────────────

  Widget _buildAncestorView(AncestorTaskSummaryDto summary) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tổng quan nhiệm vụ')),
      backgroundColor: AppColors.surfaceDarkest,
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceMedium,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border, width: 0.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.visibility_outlined,
                          size: 14, color: AppColors.accent),
                      SizedBox(width: 6),
                      Text(
                        'GIÁM SÁT CẤP TRÊN',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.accent,
                          letterSpacing: 1,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(summary.title,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                        color: AppColors.textPrimary,
                      )),
                  const SizedBox(height: 12),
                  _infoRow('Trạng thái', summary.status),
                  if (summary.assignee != null)
                    _infoRow('Người thực hiện', summary.assignee!),
                  if (summary.deadline != null)
                    _infoRow('Hạn chót', summary.deadline!),
                  _infoRow(
                      'Quá hạn', summary.isOverdue ? 'Có' : 'Không'),
                  if (summary.completionResult != null)
                    _infoRow('Kết quả', summary.completionResult!),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const InlineErrorBanner(
              message:
                  'Bạn chỉ có quyền giám sát cấp trên. Bình luận, tài liệu và hoạt động không thể truy cập.',
            ),
          ],
        ).animate().fadeIn(),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(label,
                style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                    fontFamily: 'Inter')),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontFamily: 'Inter')),
          ),
        ],
      ),
    );
  }

  // ── Full task detail ────────────────────────────────────────────────────────

  Widget _buildFullView(TaskDto task) {
    final user = ref.read(currentUserProvider);
    final isCreator = user?.id == task.creatorId;
    final isAssignee = user?.id == task.assigneeId;
    final dateFormatter = DateFormat('dd/MM/yyyy HH:mm');

    return NestedScrollView(
      headerSliverBuilder: (context, _) => [
        SliverAppBar(
          pinned: true,
          backgroundColor: AppColors.surfaceDark,
          foregroundColor: AppColors.textPrimary,
          expandedHeight: 180,
          flexibleSpace: FlexibleSpaceBar(
            titlePadding:
                const EdgeInsets.only(left: 16, bottom: 56),
            title: Text(
              task.title,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: AppColors.textPrimary,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            background: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.primary, AppColors.surfaceDark],
                ),
              ),
            ),
          ),
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: AppColors.accent,
            labelColor: AppColors.accent,
            unselectedLabelColor: AppColors.textMuted,
            labelStyle: const TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
            tabs: const [
              Tab(text: 'Chi tiết'),
              Tab(text: 'Bình luận'),
              Tab(text: 'Hoạt động'),
              Tab(text: 'Tài liệu'),
              Tab(text: 'Thành viên'),
            ],
          ),
        ),
      ],
      body: TabBarView(
        controller: _tabController,
        children: [
          _DetailsTab(
              task: task,
              isCreator: isCreator,
              isAssignee: isAssignee,
              dateFormatter: dateFormatter),
          _CommentsTab(taskId: widget.taskId, task: task),
          _ActivityTab(taskId: widget.taskId),
          _DocumentsTab(task: task),
          _ParticipantsTab(
            taskId: widget.taskId,
            isCreator: isCreator,
          ),
        ],
      ),
    );
  }
}

// ── Details Tab ────────────────────────────────────────────────────────────

class _DetailsTab extends ConsumerStatefulWidget {
  const _DetailsTab({
    required this.task,
    required this.isCreator,
    required this.isAssignee,
    required this.dateFormatter,
  });

  final TaskDto task;
  final bool isCreator;
  final bool isAssignee;
  final DateFormat dateFormatter;

  @override
  ConsumerState<_DetailsTab> createState() => _DetailsTabState();
}

class _DetailsTabState extends ConsumerState<_DetailsTab> {
  bool _isTransitioning = false;

  bool get isTransitioning => _isTransitioning;

  void _invalidateRelatedProviders([TaskDto? t]) {
    final target = t ?? widget.task;
    ref.invalidate(taskDetailProvider(target.id));
    if (target.parentTaskId != null && target.parentTaskId!.isNotEmpty) {
      ref.invalidate(taskDetailProvider(target.parentTaskId!));
    }
    ref.invalidate(taskListProvider);
  }

  Future<void> _transition(String newStatus, {String? reason}) async {
    setState(() => _isTransitioning = true);
    try {
      final repo = ref.read(tasksRepositoryProvider);
      await repo.updateStatus(widget.task.id, newStatus, reason: reason);
      _invalidateRelatedProviders();
      if (mounted) AppSnackbar.showSuccess(context, 'Đã cập nhật nhiệm vụ');
    } on AppError catch (e) {
      if (mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
    } finally {
      if (mounted) setState(() => _isTransitioning = false);
    }
  }

  Future<void> _submitTask() async {
    final textController = TextEditingController();
    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surfaceMedium,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => _SubmitSheet(controller: textController),
    );
    if (result != null && result.isNotEmpty) {
      setState(() => _isTransitioning = true);
      try {
        final repo = ref.read(tasksRepositoryProvider);
        final submission = await repo.submitTask(widget.task.id, result);
        _invalidateRelatedProviders();
        if (mounted) {
          AppSnackbar.showSuccess(
            context,
            'Đã nộp nhiệm vụ để đánh giá (${submission.id.substring(0, 8)})',
          );
        }
      } on AppError catch (e) {
        if (mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
      } finally {
        if (mounted) setState(() => _isTransitioning = false);
      }
    }
  }

  Future<void> _editTask() async {
    final titleController = TextEditingController(text: widget.task.title);
    final descController = TextEditingController(text: widget.task.description ?? '');
    DateTime? deadline = widget.task.deadline;

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surfaceMedium,
          title: const Text('Chỉnh sửa nhiệm vụ', style: TextStyle(color: AppColors.textPrimary)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleController,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Tiêu đề *',
                    labelStyle: TextStyle(color: AppColors.textMuted),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: descController,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Mô tả',
                    labelStyle: TextStyle(color: AppColors.textMuted),
                  ),
                  minLines: 2,
                  maxLines: 4,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: deadline ?? DateTime.now(),
                      firstDate: DateTime.now().subtract(const Duration(days: 365)),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (date != null) {
                      setDialogState(() => deadline = date);
                    }
                  },
                  icon: const Icon(Icons.calendar_today_outlined, size: 16, color: AppColors.textPrimary),
                  label: Text(
                      deadline == null
                          ? 'Đặt hạn chót'
                          : DateFormat('dd/MM/yyyy').format(deadline!),
                      style: const TextStyle(color: AppColors.textPrimary)),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () {
                if (titleController.text.trim().isNotEmpty) {
                  Navigator.pop(ctx, true);
                }
              },
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );

    if (result == true) {
      setState(() => _isTransitioning = true);
      try {
        final repo = ref.read(tasksRepositoryProvider);
        await repo.updateTask(
          widget.task.id,
          title: titleController.text.trim(),
          description: descController.text.trim().isEmpty ? null : descController.text.trim(),
          deadline: deadline?.toUtc().toIso8601String(),
        );
        _invalidateRelatedProviders();
        if (mounted) AppSnackbar.showSuccess(context, 'Đã cập nhật nhiệm vụ');
      } on AppError catch (e) {
        if (mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
      } finally {
        if (mounted) setState(() => _isTransitioning = false);
      }
    }
  }

  Future<void> _assignReviewer() async {
    final selectedUser = await showModalBottomSheet<UserDto>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const SelectMemberSheet(title: 'Chọn người duyệt chỉ định'),
    );
    if (selectedUser != null && selectedUser.id.isNotEmpty) {
      setState(() => _isTransitioning = true);
      try {
        final repo = ref.read(tasksRepositoryProvider);
        await repo.assignReviewer(widget.task.id, selectedUser.id);
        _invalidateRelatedProviders();
        if (mounted) AppSnackbar.showSuccess(context, 'Đã chỉ định người duyệt thành công');
      } on AppError catch (e) {
        if (mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
      } finally {
        if (mounted) setState(() => _isTransitioning = false);
      }
    }
  }

  Future<void> _createChildTask() async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.surfaceMedium,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => CreateTaskSheet(parentTaskId: widget.task.id),
    );
    if (result == true) {
      _invalidateRelatedProviders();
    }
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final usersAsync = ref.watch(usersListProvider);
    final userList = usersAsync.asData?.value;
    final reviewerUser = userList?.firstWhere(
      (u) => u.id == task.reviewerId,
      orElse: () => UserDto(
        id: task.reviewerId ?? '',
        email: task.reviewerId ?? '',
        role: 'EMPLOYEE',
        isLocked: false,
        capabilities: const [],
        createdAt: DateTime.now(),
      ),
    );
    final reviewerName = (reviewerUser != null && reviewerUser.email != task.reviewerId)
        ? reviewerUser.displayName
        : (task.reviewerId != null
            ? (task.reviewerId!.length >= 8 ? task.reviewerId!.substring(0, 8) : task.reviewerId!)
            : 'Chưa chỉ định');

    final creatorUser = userList?.firstWhere(
      (u) => u.id == task.creatorId,
      orElse: () => UserDto(
        id: task.creatorId,
        email: task.creatorId,
        role: 'EMPLOYEE',
        isLocked: false,
        capabilities: const [],
        createdAt: DateTime.now(),
      ),
    );
    final creatorName = (creatorUser != null && creatorUser.email != task.creatorId)
        ? creatorUser.displayName
        : (task.creatorId.length >= 8 ? task.creatorId.substring(0, 8) : task.creatorId);

    final assigneeUser = task.assigneeId != null
        ? userList?.firstWhere(
            (u) => u.id == task.assigneeId,
            orElse: () => UserDto(
              id: task.assigneeId!,
              email: task.assigneeId!,
              role: 'EMPLOYEE',
              isLocked: false,
              capabilities: const [],
              createdAt: DateTime.now(),
            ),
          )
        : null;
    final assigneeName = (assigneeUser != null && assigneeUser.email != task.assigneeId)
        ? assigneeUser.displayName
        : (task.assigneeId != null
            ? (task.assigneeId!.length >= 8 ? task.assigneeId!.substring(0, 8) : task.assigneeId!)
            : 'Chưa giao');

    return RefreshIndicator(
      color: AppColors.accent,
      backgroundColor: AppColors.surfaceMedium,
      onRefresh: () async {
        _invalidateRelatedProviders();
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                TaskStatusChip(status: task.status),
                const SizedBox(width: 8),
                if (task.isOverdue) const OverdueBadge(),
                if (task.isBlocked) const BlockedBadge(),
              ],
            ),

            if (task.childTaskCount > 0) ...[
              const SizedBox(height: 20),
              const _SectionHeader(title: 'Tiến độ thực hiện'),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMedium,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border, width: 0.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Đã hoàn thành ${task.completionPercentage.toStringAsFixed(0)}%',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${task.approvedChildTaskCount}/${task.childTaskCount} nhiệm vụ con',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: task.completionPercentage / 100,
                        backgroundColor: AppColors.surfaceLight,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          task.completionColor == 'GREEN'
                              ? AppColors.successGreen
                              : task.completionColor == 'RED'
                                  ? AppColors.alertRed
                                  : AppColors.warningOrange,
                        ),
                        minHeight: 8,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 20),

            if (task.description != null) ...[
              const _SectionHeader(title: 'Mô tả'),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMedium,
                  borderRadius: BorderRadius.circular(10),
                  border:
                      Border.all(color: AppColors.border, width: 0.5),
                ),
                child: Text(
                  task.description!,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    color: AppColors.textPrimary,
                    height: 1.6,
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],

            const _SectionHeader(title: 'Thông tin'),
            const SizedBox(height: 8),
            _InfoCard(children: [
              _InfoRow(
                icon: Icons.create_rounded,
                label: 'Người tạo',
                value: creatorName,
              ),
              _InfoRow(
                icon: Icons.person_outline_rounded,
                label: 'Người thực hiện',
                value: assigneeName,
              ),
              _InfoRow(
                icon: Icons.verified_user_outlined,
                label: 'Người duyệt',
                value: reviewerName,
              ),
              if (task.deadline != null)
                _InfoRow(
                  icon: Icons.calendar_today_outlined,
                  label: 'Hạn chót',
                  value: widget.dateFormatter.format(task.deadline!),
                  valueColor: task.isOverdue ? AppColors.alertRed : null,
                ),
              if (task.isBlocked && task.blockReason != null)
                _InfoRow(
                  icon: Icons.block_rounded,
                  label: 'Lý do bị chặn',
                  value: task.blockReason!,
                  valueColor: AppColors.warningOrange,
                ),
              if (task.completionResult != null)
                _InfoRow(
                  icon: Icons.fact_check_outlined,
                  label: 'Kết quả',
                  value: task.completionResult!,
                ),
              _InfoRow(
                icon: Icons.access_time_rounded,
                label: 'Thời gian tạo',
                value: widget.dateFormatter.format(task.createdAt),
              ),
            ]),

            const SizedBox(height: 24),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const _SectionHeader(title: 'Nhiệm vụ con'),
                if (widget.isCreator || widget.isAssignee)
                  TextButton.icon(
                    onPressed: _createChildTask,
                    icon: const Icon(Icons.add_rounded, size: 16),
                    label: const Text('Thêm nhiệm vụ con', style: TextStyle(fontSize: 12)),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.accent,
                      padding: EdgeInsets.zero,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (task.children.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMedium,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border, width: 0.5),
                ),
                child: const Text(
                  'Nhiệm vụ này chưa có nhiệm vụ con nào.',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    color: AppColors.textMuted,
                  ),
                  textAlign: TextAlign.center,
                ),
              )
            else
              ...task.children.map((child) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMedium,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border, width: 0.5),
                    ),
                    child: ListTile(
                      onTap: () async {
                        await context.push('/tasks/${child.id}');
                        if (mounted) {
                          _invalidateRelatedProviders();
                        }
                      },
                      title: Text(
                        child.title,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        'Trạng thái: ${child.status.displayLabel}',
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                      ),
                      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: AppColors.textMuted),
                    ),
                  )),

            const SizedBox(height: 24),

            if (!task.status.isTerminal) ...[
              const _SectionHeader(title: 'Thao tác'),
              const SizedBox(height: 12),
              _buildActions(task),
            ],

            const SizedBox(height: 40),
          ],
        ).animate().fadeIn(duration: 300.ms),
      ),
    );
  }

  Widget _buildActions(TaskDto task) {
    final actions = <_ActionButton>[];
    final user = ref.read(currentUserProvider);
    final isReviewer = user?.id == task.reviewerId || (task.reviewerId == null && widget.isCreator);

    if (widget.isAssignee) {
      if (task.status == TaskStatus.assigned ||
          task.status == TaskStatus.needRevision) {
        actions.add(_ActionButton(
          label: 'Bắt đầu làm',
          icon: Icons.play_arrow_rounded,
          color: AppColors.statusInProgress,
          onPressed: () => _transition('IN_PROGRESS'),
        ));
      }
      if (task.status == TaskStatus.inProgress) {
        actions.add(_ActionButton(
          label: 'Nộp để đánh giá',
          icon: Icons.send_rounded,
          color: AppColors.statusWaitingReview,
          onPressed: _submitTask,
        ));
        if (!task.isBlocked) {
          actions.add(_ActionButton(
            label: 'Đánh dấu bị chặn',
            icon: Icons.block_rounded,
            color: AppColors.warningOrange,
            onPressed: () => _showBlockDialog(task),
          ));
        }
        if (task.isBlocked) {
          actions.add(_ActionButton(
            label: 'Mở chặn',
            icon: Icons.lock_open_rounded,
            color: AppColors.successGreen,
            onPressed: () async {
              setState(() => _isTransitioning = true);
              try {
                final repo = ref.read(tasksRepositoryProvider);
                await repo.unblockTask(task.id);
                _invalidateRelatedProviders(task);
                if (mounted) {
                  AppSnackbar.showSuccess(context, 'Đã mở chặn nhiệm vụ');
                }
              } on AppError catch (e) {
                if (mounted) {
                  AppSnackbar.showError(context, errorDisplayMessage(e));
                }
              } finally {
                if (mounted) setState(() => _isTransitioning = false);
              }
            },
          ));
        }
      }
    }

    if (widget.isCreator) {
      if (task.status == TaskStatus.created) {
        if (task.assigneeId == null) {
          actions.add(_ActionButton(
            label: 'Giao nhiệm vụ',
            icon: Icons.person_add_rounded,
            color: AppColors.accent,
            onPressed: () => _showAssignDialog(task),
          ));
        }
        actions.add(_ActionButton(
          label: 'Hủy nhiệm vụ',
          icon: Icons.cancel_outlined,
          color: AppColors.alertRed,
          onPressed: () => _transition('CANCELLED'),
        ));
      }

      actions.add(_ActionButton(
        label: 'Chỉnh sửa thông tin',
        icon: Icons.edit_rounded,
        color: AppColors.infoBlue,
        onPressed: _editTask,
      ));

      actions.add(_ActionButton(
        label: 'Gán người duyệt chỉ định',
        icon: Icons.assignment_ind_rounded,
        color: AppColors.accent,
        onPressed: _assignReviewer,
      ));
    }

    if (isReviewer && task.status == TaskStatus.waitingReview) {
      actions.add(_ActionButton(
        label: 'Duyệt',
        icon: Icons.check_circle_outline_rounded,
        color: AppColors.successGreen,
        onPressed: () => _reviewSubmission(task, 'APPROVED'),
      ));
      actions.add(_ActionButton(
        label: 'Yêu cầu sửa đổi',
        icon: Icons.edit_note_rounded,
        color: AppColors.warningOrange,
        onPressed: () => _showReviewCommentSheet(task, 'NEED_REVISION'),
      ));
      actions.add(_ActionButton(
        label: 'Từ chối',
        icon: Icons.cancel_outlined,
        color: AppColors.alertRed,
        onPressed: () => _showReviewCommentDialog(task, 'REJECTED'),
      ));
    }

    if (actions.isEmpty) return const SizedBox.shrink();

    return Column(
      children: actions
          .asMap()
          .entries
          .map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: e.value,
              ))
          .toList(),
    );
  }

  Future<void> _showBlockDialog(TaskDto task) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceMedium,
        title: const Text('Chặn nhiệm vụ',
            style: TextStyle(color: AppColors.textPrimary)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(
            hintText: 'Lý do chặn...',
            hintStyle: TextStyle(color: AppColors.textMuted),
          ),
          minLines: 2,
          maxLines: 4,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(ctx, controller.text),
            child: const Text('Chặn'),
          ),
        ],
      ),
    );
    if (reason != null && reason.isNotEmpty) {
      setState(() => _isTransitioning = true);
      try {
        final repo = ref.read(tasksRepositoryProvider);
        await repo.blockTask(task.id, reason);
        _invalidateRelatedProviders(task);
        if (mounted) AppSnackbar.showSuccess(context, 'Đã chặn nhiệm vụ');
      } on AppError catch (e) {
        if (mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
      } finally {
        if (mounted) setState(() => _isTransitioning = false);
      }
    }
  }
  Future<void> _showAssignDialog(TaskDto task) async {
    final selectedUser = await showModalBottomSheet<UserDto>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const SelectMemberSheet(title: 'Giao nhiệm vụ cho thành viên'),
    );
    if (selectedUser != null && selectedUser.id.isNotEmpty) {
      final assigneeId = selectedUser.id;
      setState(() => _isTransitioning = true);
      try {
        final repo = ref.read(tasksRepositoryProvider);
        await repo.assignTask(task.id, assigneeId);
        _invalidateRelatedProviders(task);
        if (mounted) AppSnackbar.showSuccess(context, 'Đã giao nhiệm vụ thành công');
      } on AppError catch (e) {
        if (mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
      } finally {
        if (mounted) setState(() => _isTransitioning = false);
      }
    }
  }

  Future<void> _reviewSubmission(
    TaskDto task,
    String decision, {
    String? comment,
  }) async {
    setState(() => _isTransitioning = true);
    try {
      final repo = ref.read(tasksRepositoryProvider);
      final submissionId = await _resolveSubmissionId(task.id);
      if (submissionId == null || submissionId.isEmpty) {
        throw const ValidationError(
          message: 'Không tìm thấy kết quả nộp nào cho nhiệm vụ này để đánh giá.',
        );
      }
      await repo.reviewSubmission(
        submissionId,
        decision: decision,
        comment: comment,
      );
      await repo.clearCachedSubmissionId(task.id);
      _invalidateRelatedProviders(task);
      if (mounted) AppSnackbar.showSuccess(context, 'Đã gửi đánh giá');
    } on AppError catch (e) {
      if (mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
    } finally {
      if (mounted) setState(() => _isTransitioning = false);
    }
  }

  Future<String?> _resolveSubmissionId(String taskId) async {
    final repo = ref.read(tasksRepositoryProvider);
    final cached = await repo.getCachedSubmissionId(taskId);
    if (cached != null && cached.isNotEmpty) return cached;
    if (!mounted) return null;

    final submissions = await repo.listSubmissions(taskId);
    if (submissions.isNotEmpty) {
      return submissions.first.id;
    }
    return null;
  }

  Future<void> _showReviewCommentSheet(TaskDto task, String decision) async {
    final textController = TextEditingController();
    final result = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surfaceMedium,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => _SubmitSheet(
        controller: textController,
        title: 'Yêu cầu sửa đổi',
        hintText: 'Những gì cần thay đổi?',
        buttonText: 'Yêu cầu sửa đổi',
      ),
    );
    if (result != null && result.isNotEmpty) {
      _reviewSubmission(task, decision, comment: result);
    }
  }

  Future<void> _showReviewCommentDialog(TaskDto task, String decision) async {
    final controller = TextEditingController();
    final comment = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceMedium,
        title: const Text('Từ chối kết quả nộp', style: TextStyle(color: AppColors.textPrimary)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(
            hintText: 'Lý do từ chối...',
            hintStyle: TextStyle(color: AppColors.textMuted),
          ),
          minLines: 2,
          maxLines: 4,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.alertRed, foregroundColor: Colors.white),
            child: const Text('Từ chối'),
          ),
        ],
      ),
    );
    if (comment != null && comment.isNotEmpty) {
      _reviewSubmission(task, decision, comment: comment);
    }
  }
}

// ── Comments Tab ───────────────────────────────────────────────────────────

class _CommentsTab extends ConsumerStatefulWidget {
  const _CommentsTab({required this.taskId, required this.task});
  final String taskId;
  final TaskDto task;

  @override
  ConsumerState<_CommentsTab> createState() => _CommentsTabState();
}

class _CommentsTabState extends ConsumerState<_CommentsTab> {
  final _commentController = TextEditingController();
  bool _isSending = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _sendComment() async {
    final content = _commentController.text.trim();
    if (content.isEmpty) return;
    setState(() => _isSending = true);
    try {
      final repo = ref.read(tasksRepositoryProvider);
      await repo.addComment(widget.taskId, content);
      _commentController.clear();
      ref.invalidate(taskCommentsProvider(widget.taskId));
    } on AppError catch (e) {
      if (mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final commentsAsync = ref.watch(taskCommentsProvider(widget.taskId));
    final dateFormatter = DateFormat('dd/MM/yyyy HH:mm');

    return Column(
      children: [
        Expanded(
          child: commentsAsync.when(
            loading: () => const AppLoadingIndicator(),
            error: (err, _) => AppErrorWidget(
              error: err is AppError
                  ? err
                  : UnknownError(message: err.toString()),
              onRetry: () =>
                  ref.invalidate(taskCommentsProvider(widget.taskId)),
            ),
            data: (comments) {
              if (comments.isEmpty) {
                return const EmptyStateWidget(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: 'Chưa có bình luận nào',
                  subtitle: 'Hãy là người đầu tiên bình luận.',
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                itemCount: comments.length,
                itemBuilder: (_, i) => _CommentBubble(
                  comment: comments[i],
                  task: widget.task,
                  dateFormatter: dateFormatter,
                ),
              );
            },
          ),
        ),

        // ── Comment input ─────────────────────────────────────────
        Container(
          padding: EdgeInsets.only(
            left: 16,
            right: 8,
            top: 10,
            bottom: MediaQuery.of(context).viewInsets.bottom + 12,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surfaceDark,
            border: Border(
                top: BorderSide(color: AppColors.divider, width: 0.5)),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _commentController,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Thêm bình luận…',
                    hintStyle:
                        const TextStyle(color: AppColors.textMuted),
                    fillColor: AppColors.surfaceLight,
                    filled: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    isDense: true,
                  ),
                  maxLines: 4,
                  minLines: 1,
                  textInputAction: TextInputAction.newline,
                ),
              ),
              const SizedBox(width: 8),
              _isSending
                  ? const SizedBox(
                      width: 36,
                      height: 36,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: AppColors.accent),
                    )
                  : IconButton(
                      onPressed: _sendComment,
                      icon: const Icon(
                        Icons.send_rounded,
                        color: AppColors.accent,
                        size: 22,
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.accent.withValues(alpha: 0.1),
                        shape: const CircleBorder(),
                        minimumSize: const Size(40, 40),
                      ),
                    ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CommentBubble extends ConsumerWidget {
  const _CommentBubble({
    required this.comment,
    required this.task,
    required this.dateFormatter,
  });

  final TaskCommentDto comment;
  final TaskDto task;
  final DateFormat dateFormatter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(currentUserProvider);
    final isMe = currentUser != null && currentUser.id == comment.authorId;
    final isCreator = comment.authorId.isNotEmpty && comment.authorId == task.creatorId;
    final isAssignee = comment.authorId.isNotEmpty && comment.authorId == task.assigneeId;

    final usersAsync = ref.watch(usersListProvider);
    final userList = usersAsync.asData?.value;
    final matchedAuthors = userList?.where((u) => u.id == comment.authorId);
    final UserDto? matchedAuthor = (matchedAuthors != null && matchedAuthors.isNotEmpty) ? matchedAuthors.first : null;

    String displayName;
    if (isMe) {
      displayName = currentUser.email.isNotEmpty ? 'Bạn (${currentUser.email})' : 'Bạn';
    } else if (matchedAuthor != null) {
      displayName = matchedAuthor.displayName;
    } else if (isCreator) {
      displayName = 'Người tạo';
    } else if (isAssignee) {
      displayName = 'Người thực hiện';
    } else {
      final shortId = comment.authorId.length >= 8
          ? comment.authorId.substring(0, 8)
          : (comment.authorId.isEmpty ? 'Không xác định' : comment.authorId);
      displayName = 'Người dùng $shortId';
    }

    String initial;
    Color avatarBg;
    if (isMe) {
      initial = currentUser.email.isNotEmpty
          ? currentUser.email.substring(0, 1).toUpperCase()
          : 'Y';
      avatarBg = AppColors.accent;
    } else if (matchedAuthor != null) {
      initial = matchedAuthor.initials;
      avatarBg = isCreator
          ? AppColors.primaryLight
          : (isAssignee ? AppColors.infoBlue : AppColors.surfaceLight);
    } else if (isCreator) {
      initial = 'C';
      avatarBg = AppColors.primaryLight;
    } else if (isAssignee) {
      initial = 'A';
      avatarBg = AppColors.infoBlue;
    } else {
      initial = comment.authorId.isNotEmpty
          ? comment.authorId.substring(0, 1).toUpperCase()
          : 'U';
      avatarBg = AppColors.surfaceLight;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Avatar
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: avatarBg,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                initial,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        displayName,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: isMe
                              ? AppColors.accent
                              : AppColors.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (!isMe && isCreator) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Người tạo',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primaryLight,
                          ),
                        ),
                      ),
                    ],
                    if (!isMe && isAssignee) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.infoBlue.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Người thực hiện',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColors.infoBlue,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(width: 8),
                    Text(
                      dateFormatter.format(comment.createdAt),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isMe
                        ? AppColors.accent.withValues(alpha: 0.08)
                        : AppColors.surfaceMedium,
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(12),
                      bottomLeft: Radius.circular(12),
                      bottomRight: Radius.circular(12),
                    ),
                    border: Border.all(
                      color: isMe
                          ? AppColors.accent.withValues(alpha: 0.3)
                          : AppColors.border,
                      width: 0.5,
                    ),
                  ),
                  child: Text(
                    comment.content,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      color: AppColors.textPrimary,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Activity Tab ───────────────────────────────────────────────────────────

class _ActivityTab extends ConsumerWidget {
  const _ActivityTab({required this.taskId});
  final String taskId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activityAsync = ref.watch(taskActivityProvider(taskId));
    final usersAsync = ref.watch(usersListProvider);
    final userList = usersAsync.asData?.value;
    final dateFormatter = DateFormat('dd/MM/yyyy HH:mm');

    return activityAsync.when(
      loading: () => const AppLoadingIndicator(),
      error: (err, _) => AppErrorWidget(
        error: err is AppError ? err : UnknownError(message: err.toString()),
        onRetry: () => ref.invalidate(taskActivityProvider(taskId)),
      ),
      data: (activities) {
        if (activities.isEmpty) {
          return const EmptyStateWidget(
            icon: Icons.history_rounded,
            title: 'Chưa có hoạt động nào',
            subtitle: 'Lịch sử hoạt động của nhiệm vụ sẽ xuất hiện ở đây.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: activities.length,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (_, i) {
            final a = activities[i];
            final matchedActors = userList?.where((u) => u.id == a.actorId);
            final UserDto? actorUser = (matchedActors != null && matchedActors.isNotEmpty) ? matchedActors.first : null;
            final actorName = actorUser?.displayName ?? (a.actorId.length >= 8 ? a.actorId.substring(0, 8) : a.actorId);

            return ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(vertical: 8),
              leading: Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: AppColors.surfaceLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.history_rounded,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
              ),
              title: Text(
                a.displayType,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w500,
                  fontSize: 13,
                ),
              ),
              subtitle: Text(
                '${dateFormatter.format(a.createdAt)} · Thực hiện bởi $actorName',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontFamily: 'Inter',
                  fontSize: 11,
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// ── Participants Tab ────────────────────────────────────────────────────────

class _DocumentsTab extends ConsumerWidget {
  const _DocumentsTab({required this.task});

  final TaskDto task;

  Future<void> _showAttachSheet(BuildContext context, WidgetRef ref) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AttachDocumentSheet(taskId: task.id),
    );
  }

  Future<void> _detach(BuildContext context, WidgetRef ref, String docId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceMedium,
        title: const Text('Gỡ đính kèm', style: TextStyle(color: AppColors.textPrimary)),
        content: const Text('Bạn có chắc chắn muốn gỡ tài liệu này khỏi nhiệm vụ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.alertRed),
            child: const Text('Gỡ bỏ', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final repo = ref.read(taskDocumentsRepositoryProvider);
        await repo.detachDocument(task.id, docId);
        ref.invalidate(taskDocumentsProvider(task.id));
        if (context.mounted) AppSnackbar.showSuccess(context, 'Đã gỡ đính kèm tài liệu');
      } on AppError catch (e) {
        if (context.mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docsAsync = ref.watch(taskDocumentsProvider(task.id));
    final dateFormatter = DateFormat('dd/MM/yyyy HH:mm');
    final currentUser = ref.watch(currentUserProvider);
    final isCreator = currentUser?.id == task.creatorId;

    return Column(
      children: [
        if (isCreator || currentUser?.id == task.assigneeId)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton.icon(
                onPressed: () => _showAttachSheet(context, ref),
                icon: const Icon(Icons.attachment_rounded, size: 18),
                label: const Text('Đính kèm tài liệu mới'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                  minimumSize: const Size(double.infinity, 44),
                ),
              ),
            ),
          ),
        Expanded(
          child: docsAsync.when(
            loading: () => const AppLoadingIndicator(),
            error: (err, _) => AppErrorWidget(
              error: err is AppError ? err : UnknownError(message: err.toString()),
              onRetry: () => ref.invalidate(taskDocumentsProvider(task.id)),
            ),
            data: (docs) {
              if (docs.isEmpty) {
                return const EmptyStateWidget(
                  icon: Icons.description_outlined,
                  title: 'Không có tài liệu đính kèm',
                  subtitle: 'Tài liệu đính kèm của nhiệm vụ sẽ xuất hiện ở đây.',
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: docs.length,
                itemBuilder: (_, i) {
                  final doc = docs[i];
                  return InkWell(
                    onTap: () => context.push('/documents/${doc.documentId}?taskId=${task.id}'),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMedium,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border, width: 0.5),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  doc.title,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              Text(
                                'v${doc.currentVersion}',
                                style: const TextStyle(
                                  color: AppColors.accent,
                                  fontFamily: 'Inter',
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                              if (isCreator) ...[
                                const SizedBox(width: 8),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.alertRed),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  onPressed: () => _detach(context, ref, doc.documentId),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${doc.documentType} • ${doc.securityLevel}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontFamily: 'Inter',
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Quyền hạn: ${doc.permissions.isEmpty ? 'Không có' : doc.permissions.map(GrantDto.formatPermissionShort).join(', ')}',
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontFamily: 'Inter',
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Đã đính kèm ${dateFormatter.format(doc.attachedAt)}',
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontFamily: 'Inter',
                              fontSize: 11,
                            ),
                          ),
                          if (doc.effectiveExpiresAt != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Truy cập đến ${dateFormatter.format(doc.effectiveExpiresAt!)}',
                              style: const TextStyle(
                                color: AppColors.warningOrange,
                                fontFamily: 'Inter',
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          if (isCreator || currentUser?.id == doc.attachedBy) ...[
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () {
                                    showModalBottomSheet(
                                      context: context,
                                      isScrollControlled: true,
                                      backgroundColor: Colors.transparent,
                                      builder: (ctx) => ManageGrantsSheet(
                                        taskId: task.id,
                                        document: doc,
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.key_rounded, size: 14),
                                  label: const Text('Quản lý quyền'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.accent,
                                    side: const BorderSide(color: AppColors.accent, width: 0.5),
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _AttachDocumentSheet extends ConsumerStatefulWidget {
  const _AttachDocumentSheet({required this.taskId});
  final String taskId;

  @override
  ConsumerState<_AttachDocumentSheet> createState() => _AttachDocumentSheetState();
}

class _AttachDocumentSheetState extends ConsumerState<_AttachDocumentSheet> {
  DocumentDto? _selectedDoc;
  TaskParticipantDto? _selectedParticipant;
  bool _canView = true;
  bool _canDownload = true;
  bool _canShare = false;
  bool _canDispose = false;
  DateTime _expiresAt = DateTime.now().add(const Duration(days: 30));
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final docsAsync = ref.watch(allDocumentsProvider);
    final participantsAsync = ref.watch(taskParticipantsProvider(widget.taskId));
    final usersAsync = ref.watch(usersListProvider);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: _selectedDoc == null
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Chọn tài liệu để đính kèm',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: docsAsync.when(
                    loading: () => const Center(child: AppLoadingIndicator()),
                    error: (err, _) => Text('Lỗi: $err', style: const TextStyle(color: AppColors.alertRed)),
                    data: (docs) {
                      if (docs.isEmpty) {
                        return const Center(child: Text('Không có tài liệu nào trong hệ thống', style: TextStyle(color: AppColors.textMuted)));
                      }
                      return ListView.builder(
                        shrinkWrap: true,
                        itemCount: docs.length,
                        itemBuilder: (ctx, i) {
                          final doc = docs[i];
                          return ListTile(
                            title: Text(doc.title, style: const TextStyle(color: AppColors.textPrimary)),
                            subtitle: Text('${doc.documentType} • ${doc.securityLevel.displayLabel}', style: const TextStyle(color: AppColors.textMuted)),
                            onTap: () => setState(() => _selectedDoc = doc),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            )
          : SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Đính kèm: ${_selectedDoc!.title}',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('Chọn thành viên được cấp quyền:', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                  const SizedBox(height: 8),
                  participantsAsync.when(
                    loading: () => const Center(child: AppLoadingIndicator()),
                    error: (err, _) => Text('Lỗi: $err', style: const TextStyle(color: AppColors.alertRed)),
                    data: (participants) {
                      if (participants.isEmpty) {
                        return const Text('Nhiệm vụ này chưa có thành viên nào.', style: TextStyle(color: AppColors.textMuted));
                      }
                      return DropdownButtonFormField<TaskParticipantDto>(
                        initialValue: _selectedParticipant,
                        dropdownColor: AppColors.surfaceMedium,
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: AppColors.surfaceMedium,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        items: participants.map((p) {
                          final userList = usersAsync.asData?.value;
                          final matchedUser = userList?.firstWhere((u) => u.id == p.userId, orElse: () => UserDto(id: p.userId, email: p.userId, role: p.role, isLocked: false, capabilities: const [], createdAt: DateTime.now()));
                          return DropdownMenuItem<TaskParticipantDto>(
                            value: p,
                            child: Text(matchedUser?.displayName ?? p.userId, style: const TextStyle(color: AppColors.textPrimary)),
                          );
                        }).toList(),
                        onChanged: (val) => setState(() => _selectedParticipant = val),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  const Text('Quyền hạn:', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                  CheckboxListTile(
                    title: const Text('Xem trước (PREVIEW)', style: TextStyle(color: AppColors.textPrimary)),
                    value: _canView,
                    onChanged: (val) => setState(() => _canView = val ?? false),
                    activeColor: AppColors.accent,
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                  CheckboxListTile(
                    title: const Text('Tải xuống (DOWNLOAD)', style: TextStyle(color: AppColors.textPrimary)),
                    value: _canDownload,
                    onChanged: (val) => setState(() => _canDownload = val ?? false),
                    activeColor: AppColors.accent,
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                  CheckboxListTile(
                    title: const Text('Ủy quyền / Chia sẻ (SHARE)', style: TextStyle(color: AppColors.textPrimary)),
                    subtitle: const Text('Cho phép người nhận chia sẻ tiếp cho người khác', style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
                    value: _canShare,
                    onChanged: (val) => setState(() => _canShare = val ?? false),
                    activeColor: AppColors.accent,
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                  CheckboxListTile(
                    title: const Text('Tiêu hủy (DISPOSE)', style: TextStyle(color: AppColors.textPrimary)),
                    subtitle: const Text('Quyền xử lý hủy tài liệu sau hạn lưu trữ', style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
                    value: _canDispose,
                    onChanged: (val) => setState(() => _canDispose = val ?? false),
                    activeColor: AppColors.accent,
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: _expiresAt,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (date != null) {
                        setState(() => _expiresAt = date);
                      }
                    },
                    icon: const Icon(Icons.calendar_today_outlined, size: 16, color: AppColors.textPrimary),
                    label: Text('Hết hạn: ${DateFormat('dd/MM/yyyy').format(_expiresAt)}', style: const TextStyle(color: AppColors.textPrimary)),
                  ),
                  const SizedBox(height: 20),
                  _isLoading
                      ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
                      : ElevatedButton(
                          onPressed: _attach,
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
                          child: const Text('Xác nhận Đính kèm', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ),
                ],
              ),
            ),
    );
  }

  Future<void> _attach() async {
    if (_selectedDoc == null) return;
    if (_selectedParticipant == null) {
      AppSnackbar.showError(context, 'Vui lòng chọn thành viên được cấp quyền');
      return;
    }
    final perms = <String>[];
    if (_canView) perms.add('PREVIEW');
    if (_canDownload) perms.add('DOWNLOAD');
    if (_canShare) perms.add('SHARE');
    if (_canDispose) perms.add('DISPOSE');
    if (perms.isEmpty) {
      AppSnackbar.showError(context, 'Vui lòng chọn ít nhất một quyền hạn');
      return;
    }
    if (_canShare && !_canView && !_canDownload) {
      AppSnackbar.showError(
        context,
        'Quyền SHARE bắt buộc phải kèm theo quyền PREVIEW hoặc DOWNLOAD',
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final repo = ref.read(taskDocumentsRepositoryProvider);
      final grant = {
        'actor_id': _selectedParticipant!.userId,
        'permissions': perms,
        'expires_at': _expiresAt.toUtc().toIso8601String(),
      };
      await repo.attachDocument(widget.taskId, documentId: _selectedDoc!.id, grants: [grant]);
      ref.invalidate(taskDocumentsProvider(widget.taskId));
      if (mounted) {
        AppSnackbar.showSuccess(context, 'Đã đính kèm tài liệu thành công');
        Navigator.pop(context);
      }
    } on AppError catch (e) {
      if (mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}

class _ParticipantsTab extends ConsumerWidget {
  const _ParticipantsTab({
    required this.taskId,
    required this.isCreator,
  });

  final String taskId;
  final bool isCreator;

  Future<void> _showAddParticipantDialog(
      BuildContext context, WidgetRef ref) async {
    final selectedUser = await showModalBottomSheet<UserDto>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const SelectMemberSheet(title: 'Thêm thành viên tham gia'),
    );

    if (selectedUser == null || !context.mounted) return;

    try {
      final repo = ref.read(tasksRepositoryProvider);
      await repo.addParticipant(
        taskId,
        userId: selectedUser.id,
        role: 'PARTICIPANT',
      );
      ref.invalidate(taskParticipantsProvider(taskId));
      if (context.mounted) {
        AppSnackbar.showSuccess(
          context,
          'Đã thêm thành viên ${selectedUser.displayName} vào nhiệm vụ',
        );
      }
    } on AppError catch (e) {
      if (context.mounted) {
        AppSnackbar.showError(context, errorDisplayMessage(e));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final participantsAsync = ref.watch(taskParticipantsProvider(taskId));
    final usersAsync = ref.watch(usersListProvider);
    final dateFormatter = DateFormat('dd/MM/yyyy');

    return participantsAsync.when(
      loading: () => const AppLoadingIndicator(),
      error: (err, _) => AppErrorWidget(
        error: err is AppError ? err : UnknownError(message: err.toString()),
        onRetry: () => ref.invalidate(taskParticipantsProvider(taskId)),
      ),
      data: (participants) {
        return Column(
          children: [
            if (isCreator)
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton.icon(
                    onPressed: () => _showAddParticipantDialog(context, ref),
                    icon: const Icon(Icons.person_add_rounded, size: 18),
                    label: const Text('Thêm thành viên'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                      minimumSize: const Size(double.infinity, 44),
                    ),
                  ),
                ),
              ),
            Expanded(
              child: participants.isEmpty
                  ? const EmptyStateWidget(
                      icon: Icons.people_outline_rounded,
                      title: 'Chưa có thành viên nào',
                      subtitle: 'Các thành viên tham gia trực tiếp sẽ xuất hiện ở đây.',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: participants.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (_, i) {
                        final p = participants[i];
                        final userList = usersAsync.asData?.value;
                        final matchedUser = userList?.firstWhere(
                          (u) => u.id == p.userId,
                          orElse: () => UserDto(
                            id: p.userId,
                            email: p.userId,
                            role: p.role,
                            isLocked: false,
                            capabilities: const [],
                            createdAt: DateTime.now(),
                          ),
                        );
                        final displayName = (matchedUser != null && matchedUser.email != p.userId)
                            ? matchedUser.displayName
                            : p.userId;

                        final roleLabel = switch (p.role) {
                          'CREATOR' => 'Người tạo',
                          'ASSIGNEE' => 'Người thực hiện',
                          'REVIEWER' => 'Người duyệt',
                          _ => 'Thành viên',
                        };

                        final roleColor = switch (p.role) {
                          'CREATOR' => AppColors.primaryBright,
                          'ASSIGNEE' => AppColors.infoBlue,
                          'REVIEWER' => AppColors.successGreen,
                          _ => AppColors.accent,
                        };

                        return ListTile(
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 6),
                          leading: CircleAvatar(
                            radius: 18,
                            backgroundColor: (matchedUser != null && matchedUser.email != p.userId)
                                ? (matchedUser.isAdmin ? AppColors.primaryLight : roleColor)
                                : AppColors.surfaceLight,
                            child: Text(
                              (matchedUser != null && matchedUser.email != p.userId)
                                  ? matchedUser.initials
                                  : '?',
                              style: TextStyle(
                                color: (matchedUser != null && matchedUser.email != p.userId)
                                    ? Colors.white
                                    : AppColors.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Text(
                            displayName,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            'Đã tham gia: ${dateFormatter.format(p.createdAt)}',
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontFamily: 'Inter',
                              fontSize: 11,
                            ),
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: roleColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: roleColor.withValues(alpha: 0.3),
                                width: 1,
                              ),
                            ),
                            child: Text(
                              roleLabel,
                              style: TextStyle(
                                color: roleColor,
                                fontFamily: 'Inter',
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

// ── Helper Widgets ─────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title.toUpperCase(),
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: AppColors.textMuted,
        letterSpacing: 1,
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceMedium,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppColors.textMuted),
          const SizedBox(width: 8),
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                  fontFamily: 'Inter'),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: valueColor ?? AppColors.textPrimary,
                fontSize: 13,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 18, color: color),
        label: Text(label, style: TextStyle(color: color)),
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: color.withValues(alpha: 0.4)),
          backgroundColor: color.withValues(alpha: 0.06),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }
}

class _SubmitSheet extends StatelessWidget {
  const _SubmitSheet({
    required this.controller,
    this.title = 'Submit Task Result',
    this.hintText = 'Describe what you completed...',
    this.buttonText = 'Submit',
  });
  
  final TextEditingController controller;
  final String title;
  final String hintText;
  final String buttonText;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title,
              style: const TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 16),
          TextField(
            controller: controller,
            style: const TextStyle(color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: const TextStyle(color: AppColors.textMuted),
            ),
            minLines: 3,
            maxLines: 6,
            autofocus: true,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(buttonText),
          ),
        ],
      ),
    );
  }
}

class SelectMemberSheet extends ConsumerStatefulWidget {
  const SelectMemberSheet({super.key, required this.title});
  final String title;

  @override
  ConsumerState<SelectMemberSheet> createState() => _SelectMemberSheetState();
}

class _SelectMemberSheetState extends ConsumerState<SelectMemberSheet> {
  final _searchController = TextEditingController();
  final _manualIdController = TextEditingController();
  String _searchQuery = '';
  bool _showManualInput = false;

  @override
  void dispose() {
    _searchController.dispose();
    _manualIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.8,
      ),
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Header
          Row(
            children: [
              const Icon(Icons.person_add_alt_1_rounded,
                  color: AppColors.accent, size: 22),
              const SizedBox(width: 10),
              Text(
                widget.title,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: AppColors.textPrimary,
                ),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.close_rounded,
                    color: AppColors.textMuted, size: 20),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Search bar
          TextField(
            controller: _searchController,
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Tìm kiếm thành viên theo tên hoặc email...',
              hintStyle:
                  const TextStyle(color: AppColors.textMuted, fontSize: 13),
              prefixIcon: const Icon(Icons.search_rounded,
                  color: AppColors.textMuted, size: 20),
              filled: true,
              fillColor: AppColors.surfaceLight,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (val) =>
                setState(() => _searchQuery = val.trim().toLowerCase()),
          ),
          const SizedBox(height: 12),

          // Users list
          Flexible(
            child: Consumer(
              builder: (context, ref, _) {
                final usersAsync = ref.watch(usersListProvider);
                return usersAsync.when(
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24.0),
                      child: AppLoadingIndicator(),
                    ),
                  ),
                  error: (err, _) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Không thể tải danh sách người dùng (${err.toString()})',
                          style: const TextStyle(
                              color: AppColors.alertRed, fontSize: 12),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: () => ref.invalidate(usersListProvider),
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: const Text('Thử lại'),
                        ),
                      ],
                    ),
                  ),
                  data: (users) {
                    final filtered = users.where((u) {
                      if (_searchQuery.isEmpty) return true;
                      return u.email.toLowerCase().contains(_searchQuery) ||
                          u.id.toLowerCase().contains(_searchQuery) ||
                          u.displayName.toLowerCase().contains(_searchQuery);
                    }).toList();

                    if (filtered.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Text(
                            users.isEmpty
                                ? 'Không tìm thấy người dùng nào.\nBạn có thể tự nhập ID thủ công bên dưới.'
                                : 'Không tìm thấy thành viên nào khớp với "$_searchQuery".',
                            style: const TextStyle(
                                color: AppColors.textMuted, fontSize: 13),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      shrinkWrap: true,
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) =>
                          const Divider(color: AppColors.divider, height: 1),
                      itemBuilder: (ctx, index) {
                        final user = filtered[index];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          leading: CircleAvatar(
                            radius: 18,
                            backgroundColor: user.isAdmin
                                ? AppColors.primaryLight
                                : AppColors.accent,
                            child: Text(
                              user.initials,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Text(
                            user.displayName,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            user.email,
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: (user.isAdmin
                                      ? AppColors.primaryLight
                                      : AppColors.accent)
                                  .withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              user.role,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: user.isAdmin
                                    ? AppColors.primaryLight
                                    : AppColors.accent,
                              ),
                            ),
                          ),
                          onTap: () => Navigator.pop(context, user),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),

          const SizedBox(height: 8),
          const Divider(color: AppColors.divider, height: 1),
          const SizedBox(height: 8),

          // Manual UUID Input Fallback
          if (!_showManualInput)
            Center(
              child: TextButton.icon(
                onPressed: () => setState(() => _showManualInput = true),
                icon: const Icon(Icons.edit_note_rounded,
                    size: 18, color: AppColors.textSecondary),
                label: const Text(
                  'Tự nhập ID người dùng',
                  style: TextStyle(
                      color: AppColors.textSecondary, fontSize: 13),
                ),
              ),
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _manualIdController,
                    style: const TextStyle(
                        color: AppColors.textPrimary, fontSize: 13),
                    decoration: const InputDecoration(
                      hintText: 'Nhập UUID người dùng (Ví dụ: 01dd776b...)',
                      hintStyle:
                          TextStyle(color: AppColors.textMuted, fontSize: 12),
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () {
                    final manualId = _manualIdController.text.trim();
                    if (manualId.isNotEmpty) {
                      Navigator.pop(
                        context,
                        UserDto(
                          id: manualId,
                          email: manualId,
                          role: 'EMPLOYEE',
                          isLocked: false,
                          capabilities: const [],
                          createdAt: DateTime.now(),
                        ),
                      );
                    }
                  },
                  child: const Text('Giao việc'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class ManageGrantsSheet extends ConsumerStatefulWidget {
  const ManageGrantsSheet({
    super.key,
    required this.taskId,
    required this.document,
  });

  final String taskId;
  final TaskDocumentDto document;

  @override
  ConsumerState<ManageGrantsSheet> createState() => _ManageGrantsSheetState();
}

class _ManageGrantsSheetState extends ConsumerState<ManageGrantsSheet> {
  List<dynamic>? _grants;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadGrants();
  }

  Future<void> _loadGrants() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final repo = ref.read(taskDocumentsRepositoryProvider);
      final list = await repo.listGrants(widget.taskId, widget.document.documentId);
      if (mounted) {
        setState(() {
          _grants = list;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _revoke(String grantId) async {
    try {
      final repo = ref.read(taskDocumentsRepositoryProvider);
      await repo.revokeGrant(
        widget.taskId,
        widget.document.documentId,
        grantId,
        reason: 'Revoked via mobile app',
      );
      if (mounted) {
        AppSnackbar.showSuccess(context, 'Đã thu hồi quyền thành công');
        _loadGrants();
      }
    } on AppError catch (e) {
      if (mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e.toString());
    }
  }

  Future<void> _addGrant() async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => AddGrantSheet(
        taskId: widget.taskId,
        documentId: widget.document.documentId,
      ),
    );
    if (result == true) {
      _loadGrants();
    }
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(usersListProvider);
    final dateFormatter = DateFormat('dd/MM/yyyy HH:mm');

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.8,
      ),
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.key_rounded, color: AppColors.accent, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Quyền truy cập: ${widget.document.title}',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded, color: AppColors.textMuted, size: 20),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: _addGrant,
            icon: const Icon(Icons.add_moderator_rounded, size: 18),
            label: const Text('Cấp quyền truy cập mới'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accent,
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _isLoading
                ? const Center(child: AppLoadingIndicator())
                : _error != null
                    ? Center(
                        child: Text(
                          'Lỗi: $_error',
                          style: const TextStyle(color: AppColors.alertRed),
                        ),
                      )
                    : _grants == null || _grants!.isEmpty
                        ? const Center(
                            child: Text(
                              'Không có phân quyền tùy chỉnh nào.',
                              style: TextStyle(color: AppColors.textMuted),
                            ),
                          )
                        : ListView.separated(
                            itemCount: _grants!.length,
                            separatorBuilder: (_, __) => const Divider(height: 1, color: AppColors.border),
                            itemBuilder: (ctx, idx) {
                              final g = _grants![idx] as Map<String, dynamic>;
                              final actorId = g['actor_id'] as String;
                              final grantId = g['id'] as String;
                              final permissions = (g['permissions'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [];
                              final expiresAtStr = g['expires_at'] as String;
                              final expiresAt = DateTime.parse(expiresAtStr);
                              final status = g['status'] as String? ?? 'ACTIVE';

                              final userList = usersAsync.asData?.value;
                              final matchedUser = userList?.firstWhere(
                                (u) => u.id == actorId,
                                orElse: () => UserDto(
                                  id: actorId,
                                  email: actorId,
                                  role: 'EMPLOYEE',
                                  isLocked: false,
                                  capabilities: const [],
                                  createdAt: DateTime.now(),
                                ),
                              );

                              final email = matchedUser != null ? matchedUser.email : actorId;
                              final isActive = status == 'ACTIVE';

                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  email,
                                  style: TextStyle(
                                    color: isActive ? AppColors.textPrimary : AppColors.textMuted,
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 4),
                                    Text(
                                      'Quyền: ${permissions.map(GrantDto.formatPermissionShort).join(", ")} (${isActive ? "Hoạt động" : "Thu hồi"})',
                                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                    ),
                                    Text(
                                      'Hết hạn: ${dateFormatter.format(expiresAt.toLocal())}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: expiresAt.isBefore(DateTime.now())
                                            ? AppColors.alertRed
                                            : AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                trailing: isActive
                                    ? IconButton(
                                        icon: const Icon(Icons.remove_circle_outline_rounded, color: AppColors.alertRed),
                                        onPressed: () => _revoke(grantId),
                                      )
                                    : const Icon(Icons.block_rounded, color: AppColors.textMuted),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}

class AddGrantSheet extends ConsumerStatefulWidget {
  const AddGrantSheet({
    super.key,
    required this.taskId,
    required this.documentId,
  });

  final String taskId;
  final String documentId;

  @override
  ConsumerState<AddGrantSheet> createState() => _AddGrantSheetState();
}

class _AddGrantSheetState extends ConsumerState<AddGrantSheet> {
  String? _selectedActorId;
  bool _readPermission = true;
  bool _downloadPermission = true;
  bool _sharePermission = false;
  bool _disposePermission = false;
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));
  TimeOfDay _selectedTime = const TimeOfDay(hour: 17, minute: 0);
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    final participantsAsync = ref.watch(taskParticipantsProvider(widget.taskId));
    final usersAsync = ref.watch(usersListProvider);

    return Container(
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surfaceMedium,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Cấp quyền truy cập mới',
            style: TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.w700,
              fontSize: 16,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          participantsAsync.when(
            loading: () => const AppLoadingIndicator(),
            error: (err, _) => Text('Lỗi: $err', style: const TextStyle(color: AppColors.alertRed)),
            data: (participants) {
              if (participants.isEmpty) {
                return const Text(
                  'Không có thành viên tham gia nào khác trong nhiệm vụ này.',
                  style: TextStyle(color: AppColors.textMuted),
                );
              }
              final userList = usersAsync.asData?.value;
              final items = participants.map((p) {
                final matchedUser = userList?.firstWhere(
                  (u) => u.id == p.userId,
                  orElse: () => UserDto(
                    id: p.userId,
                    email: p.userId,
                    role: 'EMPLOYEE',
                    isLocked: false,
                    capabilities: const [],
                    createdAt: DateTime.now(),
                  ),
                );
                final email = matchedUser != null ? matchedUser.email : p.userId;
                return DropdownMenuItem<String>(
                  value: p.userId,
                  child: Text(email, style: const TextStyle(color: AppColors.textPrimary)),
                );
              }).toList();

              return DropdownButtonFormField<String>(
                initialValue: _selectedActorId,
                items: items,
                onChanged: (val) => setState(() => _selectedActorId = val),
                dropdownColor: AppColors.surfaceMedium,
                decoration: const InputDecoration(
                  labelText: 'Thành viên được cấp quyền *',
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          const Text(
            'QUYỀN HẠN',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textMuted),
          ),
          CheckboxListTile(
            title: const Text('Xem trước (PREVIEW)', style: TextStyle(color: AppColors.textPrimary)),
            value: _readPermission,
            onChanged: (val) => setState(() => _readPermission = val ?? false),
            controlAffinity: ListTileControlAffinity.leading,
          ),
          CheckboxListTile(
            title: const Text('Tải xuống (DOWNLOAD)', style: TextStyle(color: AppColors.textPrimary)),
            value: _downloadPermission,
            onChanged: (val) => setState(() => _downloadPermission = val ?? false),
            controlAffinity: ListTileControlAffinity.leading,
          ),
          CheckboxListTile(
            title: const Text('Ủy quyền / Chia sẻ (SHARE)', style: TextStyle(color: AppColors.textPrimary)),
            subtitle: const Text('Cho phép người nhận chia sẻ tiếp cho người khác', style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
            value: _sharePermission,
            onChanged: (val) => setState(() => _sharePermission = val ?? false),
            controlAffinity: ListTileControlAffinity.leading,
          ),
          CheckboxListTile(
            title: const Text('Tiêu hủy (DISPOSE)', style: TextStyle(color: AppColors.textPrimary)),
            subtitle: const Text('Quyền xử lý hủy tài liệu sau hạn lưu trữ', style: TextStyle(color: AppColors.textMuted, fontSize: 11)),
            value: _disposePermission,
            onChanged: (val) => setState(() => _disposePermission = val ?? false),
            controlAffinity: ListTileControlAffinity.leading,
          ),
          const SizedBox(height: 16),
          const Text(
            'THỜI HẠN TRUY CẬP',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textMuted),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _selectedDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (d != null) {
                      setState(() => _selectedDate = d);
                    }
                  },
                  icon: const Icon(Icons.calendar_today_rounded, size: 16),
                  label: Text(DateFormat('dd/MM/yyyy').format(_selectedDate)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final t = await showTimePicker(
                      context: context,
                      initialTime: _selectedTime,
                    );
                    if (t != null) {
                      setState(() => _selectedTime = t);
                    }
                  },
                  icon: const Icon(Icons.access_time_rounded, size: 16),
                  label: Text(_selectedTime.format(context)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: _isSaving ? null : () => Navigator.pop(context),
                child: const Text('Hủy'),
              ),
              const SizedBox(width: 12),
              ElevatedButton(
                onPressed: _isSaving ? null : _save,
                child: _isSaving
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Cấp quyền'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    if (_selectedActorId == null) {
      AppSnackbar.showError(context, 'Vui lòng chọn thành viên');
      return;
    }
    final permissions = <String>[];
    if (_readPermission) permissions.add('PREVIEW');
    if (_downloadPermission) permissions.add('DOWNLOAD');
    if (_sharePermission) permissions.add('SHARE');
    if (_disposePermission) permissions.add('DISPOSE');
    if (permissions.isEmpty) {
      AppSnackbar.showError(context, 'Vui lòng chọn ít nhất một quyền hạn');
      return;
    }
    if (_sharePermission && !_readPermission && !_downloadPermission) {
      AppSnackbar.showError(
        context,
        'Quyền SHARE bắt buộc phải kèm theo quyền PREVIEW hoặc DOWNLOAD',
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(taskDocumentsRepositoryProvider);
      final expiresAt = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      );

      await repo.addGrant(
        widget.taskId,
        widget.documentId,
        actorId: _selectedActorId!,
        permissions: permissions,
        expiresAt: expiresAt.toUtc().toIso8601String(),
      );

      if (mounted) {
        AppSnackbar.showSuccess(context, 'Cấp quyền thành công');
        Navigator.pop(context, true);
      }
    } on AppError catch (e) {
      if (mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}
