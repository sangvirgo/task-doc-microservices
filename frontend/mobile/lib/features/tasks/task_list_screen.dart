// lib/features/tasks/task_list_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/errors/app_error.dart';
import '../../core/models/task_model.dart';
import '../../core/models/user_model.dart';
import 'task_detail_screen.dart';
import '../../shared/app_theme.dart';
import '../../shared/widgets/decorative_patterns.dart';
import '../../shared/widgets/empty_state_widget.dart';
import '../../shared/widgets/error_widget.dart';
import '../../shared/widgets/loading_widget.dart';
import '../../shared/widgets/status_chip.dart';
import 'tasks_repository.dart';

// ── State provider ─────────────────────────────────────────────────────────

final taskListFilterProvider =
    StateProvider<TaskFilter>((ref) => TaskFilter.assignedToMe);

enum TaskFilter {
  assignedToMe('Được giao cho tôi', Icons.person_pin_circle_rounded),
  createdByMe('Tôi đã tạo', Icons.add_task_rounded),
  all('Tất cả nhiệm vụ', Icons.view_kanban_outlined);

  const TaskFilter(this.label, this.icon);
  final String label;
  final IconData icon;
}

final taskListProvider =
    FutureProvider.family<List<TaskDto>, TaskFilter>((ref, filter) async {
  final repo = ref.read(tasksRepositoryProvider);
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];

  return repo.listTasks(
    assigneeId: filter == TaskFilter.assignedToMe ? user.id : null,
    creatorId: filter == TaskFilter.createdByMe ? user.id : null,
  );
});

// ── Screen ─────────────────────────────────────────────────────────────────

class TaskListScreen extends ConsumerWidget {
  const TaskListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(taskListFilterProvider);
    final tasksAsync = ref.watch(taskListProvider(filter));

    return Scaffold(
      backgroundColor: AppColors.surfaceDarkest,
      appBar: _buildAppBar(context, ref, filter),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateTaskSheet(context, ref, filter),
        backgroundColor: AppColors.accent,
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
      body: DotGridBackground(
        child: Column(
          children: [
            // ── Horizontal Filter Pill Bar ─────────────────────────────────
            _buildFilterPills(ref, filter),

            // ── Task List Content ──────────────────────────────────────────
            Expanded(
              child: RefreshIndicator(
                color: AppColors.accent,
                backgroundColor: AppColors.surfaceMedium,
                onRefresh: () async {
                  ref.invalidate(taskListProvider(filter));
                },
                child: tasksAsync.when(
                  loading: () => const ShimmerCardList(count: 6),
                  error: (err, _) => AppErrorWidget(
                    error: err is AppError
                        ? err
                        : UnknownError(message: err.toString()),
                    onRetry: () => ref.invalidate(taskListProvider(filter)),
                  ),
                  data: (tasks) => _buildTaskList(context, ref, tasks),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCreateTaskSheet(
      BuildContext context, WidgetRef ref, TaskFilter filter) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.surfaceMedium,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => const CreateTaskSheet(),
    );
    if (result == true) {
      ref.invalidate(taskListProvider);
    }
  }

  AppBar _buildAppBar(
      BuildContext context, WidgetRef ref, TaskFilter filter) {
    return AppBar(
      backgroundColor: AppColors.surfaceDark,
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              '#',
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontWeight: FontWeight.w900,
                fontSize: 18,
                color: AppColors.accent,
              ),
            ),
          ),
          const SizedBox(width: 10),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'không-gian-nhiệm-vụ',
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.2,
                ),
              ),
              Text(
                'Nhiệm vụ nhóm & Luồng công việc',
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: 11,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh_rounded, color: AppColors.textSecondary),
          tooltip: 'Tải lại danh sách',
          onPressed: () => ref.invalidate(taskListProvider(filter)),
        ),
      ],
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(0.8),
        child: Divider(height: 0.8, color: AppColors.divider),
      ),
    );
  }

  Widget _buildFilterPills(WidgetRef ref, TaskFilter currentFilter) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark.withValues(alpha: 0.5),
        border: const Border(
          bottom: BorderSide(color: AppColors.divider, width: 0.6),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: TaskFilter.values.map((f) {
            final isSelected = f == currentFilter;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: () =>
                    ref.read(taskListFilterProvider.notifier).state = f,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary.withValues(alpha: 0.1)
                        : AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primary
                          : AppColors.border,
                      width: isSelected ? 1.2 : 0.8,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        f.icon,
                        size: 14,
                        color: isSelected
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        f.label,
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 13,
                          fontWeight:
                              isSelected ? FontWeight.w800 : FontWeight.w600,
                          color: isSelected
                              ? AppColors.primary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildTaskList(BuildContext context, WidgetRef ref, List<TaskDto> tasks) {
    if (tasks.isEmpty) {
      return const EmptyStateWidget(
        icon: Icons.task_outlined,
        title: 'Không tìm thấy nhiệm vụ',
        subtitle: 'Hiện tại bạn không có nhiệm vụ nào khớp với bộ lọc này.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.only(top: 12, bottom: 100),
      itemCount: tasks.length,
      itemBuilder: (context, index) => _TaskCard(
        task: tasks[index],
        onTap: () async {
          await context.push('/tasks/${tasks[index].id}');
          ref.invalidate(taskListProvider);
        },
      ).animate().fadeIn(
            delay: Duration(milliseconds: index * 35),
            duration: 250.ms,
          ),
    );
  }
}

// ── Task Card ──────────────────────────────────────────────────────────────

class _TaskCard extends StatelessWidget {
  const _TaskCard({required this.task, required this.onTap});

  final TaskDto task;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dateFormatter = DateFormat('MMM d, yyyy');

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: GlassCard(
        padding: const EdgeInsets.all(16),
        borderRadius: 16,
        borderColor: task.isBlocked
            ? AppColors.warningOrange.withValues(alpha: 0.5)
            : task.isOverdue
                ? AppColors.alertRed.withValues(alpha: 0.5)
                : AppColors.border,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    task.title,
                    style: const TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.2,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.border, width: 0.8),
                  ),
                  child: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),

            // Badges Row
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                TaskStatusChip(status: task.status),
                if (task.isOverdue) const OverdueBadge(),
                if (task.isBlocked) const BlockedBadge(),
              ],
            ),

            if (task.childTaskCount > 0) ...[
              const SizedBox(height: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Tiến độ: ${task.completionPercentage.toStringAsFixed(0)}%',
                        style: const TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        '${task.approvedChildTaskCount}/${task.childTaskCount} nhiệm vụ con',
                        style: const TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 11,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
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
                      minHeight: 6,
                    ),
                  ),
                ],
              ),
            ],

            if (task.deadline != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: task.isOverdue
                      ? AppColors.alertRed.withValues(alpha: 0.12)
                      : AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: task.isOverdue
                        ? AppColors.alertRed.withValues(alpha: 0.3)
                        : AppColors.border,
                    width: 0.8,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.event_outlined,
                      size: 14,
                      color: task.isOverdue
                          ? AppColors.alertRed
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Hạn chót ${dateFormatter.format(task.deadline!)}',
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: task.isOverdue
                            ? AppColors.alertRed
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Create Task Sheet ──────────────────────────────────────────────────────

class CreateTaskSheet extends ConsumerStatefulWidget {
  const CreateTaskSheet({super.key, this.parentTaskId});
  final String? parentTaskId;

  @override
  ConsumerState<CreateTaskSheet> createState() => _CreateTaskSheetState();
}

class _CreateTaskSheetState extends ConsumerState<CreateTaskSheet> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  DateTime? _deadline;
  UserDto? _selectedAssignee;
  UserDto? _selectedReviewer;
  bool _isLoading = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;

    if (_selectedAssignee != null &&
        _selectedReviewer != null &&
        _selectedAssignee!.id == _selectedReviewer!.id) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Người thực hiện và Người duyệt không được là cùng một người.'),
          backgroundColor: AppColors.alertRed,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final repo = ref.read(tasksRepositoryProvider);
      await repo.createTask(
        title: title,
        description: _descriptionController.text.trim(),
        deadline: _deadline?.toUtc().toIso8601String(),
        assigneeId: _selectedAssignee?.id,
        reviewerId: _selectedReviewer?.id,
        parentTaskId: widget.parentTaskId,
      );
      if (mounted) Navigator.pop(context, true);
    } on AppError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message),
            backgroundColor: AppColors.alertRed,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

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
          Text(
              widget.parentTaskId != null
                  ? 'Tạo nhiệm vụ con mới'
                  : 'Tạo nhiệm vụ mới',
              style: const TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontWeight: FontWeight.w700,
                  fontSize: 17,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 16),
          TextField(
            controller: _titleController,
            style: const TextStyle(color: AppColors.textPrimary),
            decoration: const InputDecoration(
              hintText: 'Tiêu đề nhiệm vụ *',
              hintStyle: TextStyle(color: AppColors.textMuted),
            ),
            autofocus: true,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _descriptionController,
            style: const TextStyle(color: AppColors.textPrimary),
            decoration: const InputDecoration(
              hintText: 'Mô tả (tùy chọn)',
              hintStyle: TextStyle(color: AppColors.textMuted),
            ),
            minLines: 2,
            maxLines: 4,
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () async {
              final selectedUser = await showModalBottomSheet<UserDto>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (ctx) => const SelectMemberSheet(title: 'Chọn người thực hiện'),
              );
              if (selectedUser != null) {
                setState(() => _selectedAssignee = selectedUser);
              }
            },
            icon: const Icon(Icons.person_outline_rounded, size: 16, color: AppColors.textPrimary),
            label: Text(
                _selectedAssignee == null
                    ? 'Chọn người thực hiện (tùy chọn)'
                    : 'Người thực hiện: ${_selectedAssignee!.displayName}',
                style: const TextStyle(color: AppColors.textPrimary)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.border),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () async {
              final selectedUser = await showModalBottomSheet<UserDto>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (ctx) => const SelectMemberSheet(title: 'Chọn người duyệt'),
              );
              if (selectedUser != null) {
                setState(() => _selectedReviewer = selectedUser);
              }
            },
            icon: const Icon(Icons.verified_user_outlined, size: 16, color: AppColors.textPrimary),
            label: Text(
                _selectedReviewer == null
                    ? 'Chọn người duyệt (mặc định: Người tạo)'
                    : 'Người duyệt: ${_selectedReviewer!.displayName}',
                style: const TextStyle(color: AppColors.textPrimary)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.border),
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: DateTime.now(),
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (date != null) {
                setState(() => _deadline = date);
              }
            },
            icon: const Icon(Icons.calendar_today_outlined, size: 16, color: AppColors.textPrimary),
            label: Text(
                _deadline == null
                    ? 'Đặt hạn chót (tùy chọn)'
                    : DateFormat('dd/MM/yyyy').format(_deadline!),
                style: const TextStyle(color: AppColors.textPrimary)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.border),
            ),
          ),
          const SizedBox(height: 16),
          _isLoading
              ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
              : ElevatedButton(
                  onPressed: _create,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Tạo mới', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
        ],
      ),
    );
  }
}
