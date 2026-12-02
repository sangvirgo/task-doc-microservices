// lib/features/audit/activity_log_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/errors/app_error.dart';
import '../../shared/app_theme.dart';
import '../../shared/widgets/decorative_patterns.dart';
import '../../shared/widgets/empty_state_widget.dart';
import '../../shared/widgets/error_widget.dart';
import '../../shared/widgets/loading_widget.dart';
import '../admin/admin_models.dart';
import 'audit_repository.dart';

const Map<String, String> _eventLabels = {
  'auth.login.failed': 'Đăng nhập thất bại',
  'auth.session.revoked': 'Thu hồi phiên đăng nhập',
  'user.locked': 'Khóa tài khoản',
  'user.unlocked': 'Mở khóa tài khoản',
  'user.capability.granted': 'Cấp quyền hệ thống',
  'user.capability.revoked': 'Thu hồi quyền hệ thống',
  'permission.decision.made': 'Quyết định phân quyền',
  'permission.grant.expired': 'Quyền truy cập hết hạn',
  'security.alert.created': 'Cảnh báo an toàn',
  'task.created': 'Tạo công việc',
  'task.deadline.changed': 'Thay đổi hạn công việc',
  'task.submitted': 'Nộp kết quả công việc',
  'task.reviewed': 'Đánh giá công việc',
  'document.created': 'Tạo tài liệu',
  'document.preview.session.created': 'Mở phiên xem trước tài liệu',
  'document.preview.page.viewed': 'Xem một trang tài liệu',
  'task.document.attached': 'Gắn tài liệu vào công việc',
  'task.document.detached': 'Gỡ tài liệu khỏi công việc',
  'record.created': 'Tạo hồ sơ',
  'record.sealed': 'Niêm phong hồ sơ',
  'record.closed': 'Đóng hồ sơ',
  'transfer.package.created': 'Tạo gói chuyển giao',
  'transfer.package.submitted': 'Nộp gói chuyển giao',
  'transfer.package.received': 'Tiếp nhận gói chuyển giao',
  'transfer.package.accepted': 'Chấp nhận gói chuyển giao',
  'transfer.package.rejected': 'Từ chối gói chuyển giao',
  'transfer.package.archived': 'Lưu trữ gói chuyển giao',
  'retention.eligible': 'Hồ sơ đủ điều kiện lưu giữ',
  'disposal.approved': 'Phê duyệt hủy hồ sơ',
  'disposal.executed': 'Đã hủy hồ sơ',
};

const Map<String, String> _domainLabels = {
  'ALL': 'Tất cả',
  'auth': 'Xác thực',
  'user': 'Tài khoản',
  'permission': 'Phân quyền',
  'security': 'An toàn',
  'task': 'Công việc',
  'document': 'Tài liệu',
  'record': 'Hồ sơ',
  'transfer': 'Chuyển giao',
  'retention': 'Lưu giữ',
  'disposal': 'Tiêu hủy',
};

final auditEventsProvider =
    FutureProvider.autoDispose.family<List<AuditEventDto>, String>((ref, domain) async {
  final repo = ref.read(auditRepositoryProvider);
  final events = await repo.listEvents(limit: 100);
  if (domain == 'ALL') return events;
  return events.where((e) {
    final prefix = e.eventType.split('.').first;
    return prefix == domain || e.resourceType.toLowerCase().contains(domain);
  }).toList();
});

class ActivityLogScreen extends ConsumerStatefulWidget {
  const ActivityLogScreen({super.key});

  @override
  ConsumerState<ActivityLogScreen> createState() => _ActivityLogScreenState();
}

class _ActivityLogScreenState extends ConsumerState<ActivityLogScreen> {
  String _selectedDomain = 'ALL';

  Color _domainColor(String eventType) {
    final prefix = eventType.split('.').first;
    switch (prefix) {
      case 'auth':
        return AppColors.primaryLight;
      case 'user':
        return AppColors.infoBlue;
      case 'permission':
        return AppColors.slackGreen;
      case 'security':
        return AppColors.alertRed;
      case 'task':
        return AppColors.warningOrange;
      case 'document':
        return AppColors.slackCyan;
      case 'record':
      case 'transfer':
        return AppColors.accentDeep;
      default:
        return AppColors.textMuted;
    }
  }

  IconData _domainIcon(String eventType) {
    final prefix = eventType.split('.').first;
    switch (prefix) {
      case 'auth':
        return Icons.lock_outline_rounded;
      case 'user':
        return Icons.person_outline_rounded;
      case 'permission':
        return Icons.vpn_key_outlined;
      case 'security':
        return Icons.shield_outlined;
      case 'task':
        return Icons.assignment_outlined;
      case 'document':
        return Icons.description_outlined;
      case 'record':
      case 'transfer':
        return Icons.inventory_2_outlined;
      default:
        return Icons.history_rounded;
    }
  }

  String _formatTime(DateTime dt) {
    return DateFormat('dd/MM/yyyy HH:mm:ss').format(dt.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final eventsAsync = ref.watch(auditEventsProvider(_selectedDomain));

    return Scaffold(
      backgroundColor: AppColors.surfaceDarkest,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceDark,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.slackPink.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.receipt_long_rounded,
                color: AppColors.slackPink,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Nhật ký hoạt động',
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontWeight: FontWeight.w800,
                    fontSize: 17.5,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
                Text(
                  'Lịch sử thao tác trong Workspace',
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      body: DotGridBackground(
        child: Column(
          children: [
            // ── Notice Banner ─────────────────────────────────────────
            Container(
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.infoBlue.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.infoBlue.withValues(alpha: 0.25)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline_rounded, size: 18, color: AppColors.infoBlue),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Nhật ký chỉ đọc · Bản ghi mật mã toàn vẹn không thể chỉnh sửa.',
                      style: TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Domain Filter Chips ───────────────────────────────────
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: _domainLabels.entries.map((entry) {
                  final isSelected = _selectedDomain == entry.key;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      selected: isSelected,
                      selectedColor: AppColors.primaryLight.withValues(alpha: 0.18),
                      backgroundColor: AppColors.surfaceMedium,
                      side: BorderSide(
                        color: isSelected ? AppColors.primary : AppColors.border,
                      ),
                      label: Text(
                        entry.value,
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 12,
                          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                          color: isSelected ? AppColors.primary : AppColors.textSecondary,
                        ),
                      ),
                      onSelected: (_) {
                        setState(() => _selectedDomain = entry.key);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 6),

            // ── Event Timeline List ───────────────────────────────────
            Expanded(
              child: eventsAsync.when(
                loading: () => const ShimmerCardList(count: 6),
                error: (err, _) => AppErrorWidget(
                  error: err is AppError ? err : UnknownError(message: err.toString()),
                  onRetry: () => ref.invalidate(auditEventsProvider(_selectedDomain)),
                ),
                data: (events) {
                  if (events.isEmpty) {
                    return const EmptyStateWidget(
                      icon: Icons.history_toggle_off_rounded,
                      title: 'Chưa có hoạt động nào',
                      subtitle: 'Các thao tác trong hệ thống sẽ được ghi nhận và hiển thị tại đây.',
                    );
                  }

                  return RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () async => ref.invalidate(auditEventsProvider(_selectedDomain)),
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 100),
                      itemCount: events.length,
                      itemBuilder: (context, index) {
                        final event = events[index];
                        final domainColor = _domainColor(event.eventType);
                        final domainIcon = _domainIcon(event.eventType);
                        final label = _eventLabels[event.eventType] ?? event.eventType;

                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMedium,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.glassBorder),
                            boxShadow: AppShadows.cardLight,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Sequence Badge & Icon
                              Column(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: domainColor.withValues(alpha: 0.12),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(domainIcon, size: 18, color: domainColor),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '#${event.sequenceNumber}',
                                    style: const TextStyle(
                                      fontFamily: 'Plus Jakarta Sans',
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 12),

                              // Content
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      label,
                                      style: const TextStyle(
                                        fontFamily: 'Plus Jakarta Sans',
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      event.eventType,
                                      style: const TextStyle(
                                        fontFamily: 'Plus Jakarta Sans',
                                        fontSize: 11,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: AppColors.surfaceLight,
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            event.resourceType,
                                            style: const TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            event.actorId != null
                                                ? 'Bởi: ${event.actorId!.substring(0, event.actorId!.length > 8 ? 8 : event.actorId!.length)}...'
                                                : 'Hệ thống tự động',
                                            style: const TextStyle(
                                              fontSize: 11,
                                              color: AppColors.textSecondary,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _formatTime(event.occurredAt),
                                      style: const TextStyle(
                                        fontFamily: 'Plus Jakarta Sans',
                                        fontSize: 11,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ).animate().fadeIn(duration: 150.ms);
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
