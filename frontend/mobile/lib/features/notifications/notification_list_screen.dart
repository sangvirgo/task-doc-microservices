// lib/features/notifications/notification_list_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/errors/app_error.dart';
import '../../core/models/notification_model.dart';
import '../../shared/app_theme.dart';
import '../../shared/widgets/app_snackbar.dart';
import '../../shared/widgets/decorative_patterns.dart';
import '../../shared/widgets/empty_state_widget.dart';
import '../../shared/widgets/error_widget.dart';
import '../../shared/widgets/loading_widget.dart';
import 'notifications_repository.dart';

// ── Provider ───────────────────────────────────────────────────────────────

final notificationListProvider =
    FutureProvider<List<NotificationDto>>((ref) async {
  final repo = ref.read(notificationsRepositoryProvider);
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  return repo.listNotifications(recipientId: user.id);
});

// ── Screen ─────────────────────────────────────────────────────────────────

class NotificationListScreen extends ConsumerWidget {
  const NotificationListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(notificationListProvider);
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      backgroundColor: AppColors.surfaceDarkest,
      appBar: AppBar(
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
                  'luồng-hoạt-động',
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
                Text(
                  'Cập nhật hệ thống & Cảnh báo',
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
          if (user != null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: TextButton.icon(
                onPressed: () async {
                  try {
                    final repo = ref.read(notificationsRepositoryProvider);
                    final count = await repo.markAllRead(user.id);
                    ref.invalidate(notificationListProvider);
                    if (context.mounted) {
                      AppSnackbar.showSuccess(
                          context, 'Đã đánh dấu $count thông báo là đã đọc');
                    }
                  } on AppError catch (e) {
                    if (context.mounted) {
                      AppSnackbar.showError(
                          context, errorDisplayMessage(e));
                    }
                  }
                },
                icon: const Icon(Icons.done_all_rounded,
                    size: 16, color: AppColors.accent),
                label: const Text(
                  'Đánh dấu đọc tất cả',
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    color: AppColors.accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(0.8),
          child: Divider(height: 0.8, color: AppColors.divider),
        ),
      ),
      body: DotGridBackground(
        child: RefreshIndicator(
          color: AppColors.accent,
          backgroundColor: AppColors.surfaceMedium,
          onRefresh: () async => ref.invalidate(notificationListProvider),
          child: notificationsAsync.when(
            loading: () => const ShimmerCardList(count: 6),
            error: (err, _) => AppErrorWidget(
              error: err is AppError
                  ? err
                  : UnknownError(message: err.toString()),
              onRetry: () => ref.invalidate(notificationListProvider),
            ),
            data: (notifications) {
              if (notifications.isEmpty) {
                return const EmptyStateWidget(
                  icon: Icons.notifications_off_outlined,
                  title: 'Không có thông báo',
                  subtitle: 'Bạn đã cập nhật hết tất cả hoạt động của không gian làm việc!',
                );
              }

              final unread =
                  notifications.where((n) => !n.isRead).toList();
              final read = notifications.where((n) => n.isRead).toList();

              return ListView(
                padding: const EdgeInsets.only(top: 12, bottom: 100),
                children: [
                  if (unread.isNotEmpty) ...[
                    _SectionDivider(
                      label: 'CẬP NHẬT CHƯA ĐỌC (${unread.length})',
                      badgeColor: AppColors.accent,
                    ),
                    ...unread.asMap().entries.map(
                      (e) => _NotificationCard(
                        notification: e.value,
                        onMarkRead: () async {
                          try {
                            final repo =
                                ref.read(notificationsRepositoryProvider);
                            await repo.markRead(e.value.id);
                            ref.invalidate(notificationListProvider);
                          } on AppError catch (err) {
                            if (context.mounted) {
                              AppSnackbar.showError(
                                  context, errorDisplayMessage(err));
                            }
                          }
                        },
                      ).animate().fadeIn(
                            delay: Duration(milliseconds: e.key * 35),
                            duration: 250.ms,
                          ),
                    ),
                  ],
                  if (read.isNotEmpty) ...[
                    const _SectionDivider(
                      label: 'HOẠT ĐỘNG TRƯỚC ĐÓ',
                      badgeColor: AppColors.textMuted,
                    ),
                    ...read.asMap().entries.map(
                      (e) => _NotificationCard(
                        notification: e.value,
                        onMarkRead: null,
                      ).animate().fadeIn(
                            delay: Duration(
                                milliseconds: (unread.length + e.key) * 25),
                            duration: 250.ms,
                          ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

// ── Notification Card ──────────────────────────────────────────────────────

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.notification,
    required this.onMarkRead,
  });

  final NotificationDto notification;
  final VoidCallback? onMarkRead;

  IconData get _typeIcon => switch (notification.type) {
        'TASK_ASSIGNED' => Icons.assignment_ind_rounded,
        'SECURITY_SESSION_REVOKED' => Icons.security_rounded,
        'SECURITY_ALERT' => Icons.warning_amber_rounded,
        'GRANT_EXPIRED' => Icons.lock_clock_outlined,
        _ => Icons.notifications_active_rounded,
      };

  Color get _typeColor => switch (notification.type) {
        'TASK_ASSIGNED' => AppColors.slackCyan,
        'SECURITY_SESSION_REVOKED' => AppColors.alertRed,
        'SECURITY_ALERT' => AppColors.warningOrange,
        'GRANT_EXPIRED' => AppColors.warningOrange,
        _ => AppColors.accent,
      };

  @override
  Widget build(BuildContext context) {
    final dateFormatter = DateFormat('dd/MM/yyyy HH:mm');
    final isUnread = !notification.isRead;
    final typeColor = _typeColor;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4.5),
      child: GlassCard(
        padding: const EdgeInsets.all(14),
        borderRadius: 16,
        onTap: () {
          if (isUnread && onMarkRead != null) {
            onMarkRead!();
          }
          final meta = notification.metadata;
          if (meta != null) {
            if (notification.type == 'TASK_ASSIGNED' && meta['task_id'] != null) {
              context.push('/tasks/${meta['task_id']}');
            } else if (notification.type == 'SECURITY_ALERT') {
              context.push('/admin');
            } else if (meta['document_id'] != null) {
              context.push('/documents/${meta['document_id']}');
            }
          }
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Category Icon Ring
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: typeColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: typeColor.withValues(alpha: 0.4),
                  width: 1,
                ),
              ),
              child: Center(
                child: Icon(
                  _typeIcon,
                  color: typeColor,
                  size: 20,
                ),
              ),
            ),
            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notification.title,
                          style: TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontWeight: isUnread
                                ? FontWeight.w800
                                : FontWeight.w600,
                            fontSize: 14.5,
                            color: AppColors.textPrimary,
                            letterSpacing: -0.1,
                          ),
                        ),
                      ),
                      if (isUnread) ...[
                        const SizedBox(width: 8),
                        const PulsingStatusDot(
                          color: AppColors.accent,
                          size: 7,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    notification.body,
                    style: const TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 13.5,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    dateFormatter.format(notification.createdAt),
                    style: const TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 12,
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionDivider extends StatelessWidget {
  const _SectionDivider({
    required this.label,
    required this.badgeColor,
  });

  final String label;
  final Color badgeColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 12,
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: badgeColor,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Divider(color: AppColors.divider, height: 1),
          ),
        ],
      ),
    );
  }
}
