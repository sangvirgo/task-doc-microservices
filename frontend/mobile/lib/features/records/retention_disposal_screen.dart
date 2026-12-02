// lib/features/records/retention_disposal_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/errors/app_error.dart';
import '../../core/models/document_model.dart';
import '../../core/models/record_model.dart';
import '../../shared/app_theme.dart';
import '../../shared/widgets/app_snackbar.dart';
import '../../shared/widgets/decorative_patterns.dart';
import '../../shared/widgets/empty_state_widget.dart';
import '../../shared/widgets/error_widget.dart';
import '../../shared/widgets/loading_widget.dart';
import '../documents/documents_repository.dart';
import 'retention_disposal_repository.dart';

final retentionHoldsProvider =
    FutureProvider.autoDispose<List<RetentionHoldDto>>((ref) async {
  return ref.read(retentionDisposalRepositoryProvider).listHolds();
});

final disposalApprovalsProvider =
    FutureProvider.autoDispose<List<DisposalApprovalDto>>((ref) async {
  return ref.read(retentionDisposalRepositoryProvider).listDisposalApprovals();
});

class RetentionDisposalScreen extends ConsumerStatefulWidget {
  const RetentionDisposalScreen({super.key});

  @override
  ConsumerState<RetentionDisposalScreen> createState() =>
      _RetentionDisposalScreenState();
}

class _RetentionDisposalScreenState
    extends ConsumerState<RetentionDisposalScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceDarkest,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceDark,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.alertRed.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.gavel_rounded,
                color: AppColors.alertRed,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Lưu giữ & Tiêu hủy',
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Lệnh giữ pháp lý & Tiêu hủy an toàn',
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
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              ref.invalidate(retentionHoldsProvider);
              ref.invalidate(disposalApprovalsProvider);
            },
            tooltip: 'Làm mới',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(icon: Icon(Icons.lock_clock_rounded, size: 18), text: 'Lệnh giữ (Holds)'),
            Tab(icon: Icon(Icons.delete_sweep_rounded, size: 18), text: 'Tiêu hủy (Disposal)'),
          ],
        ),
      ),
      body: DotGridBackground(
        child: TabBarView(
          controller: _tabController,
          children: const [
            _HoldsTab(),
            _DisposalTab(),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// 1. HOLDS TAB
// ══════════════════════════════════════════════════════════════════════════════

class _HoldsTab extends ConsumerWidget {
  const _HoldsTab();

  void _showPlaceHoldDialog(BuildContext context, WidgetRef ref) {
    DocumentDto? selectedDoc;
    final reasonController = TextEditingController();
    final docIdManualController = TextEditingController();
    bool showManual = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          final docsAsync = ref.watch(
            FutureProvider.autoDispose<List<DocumentDto>>((r) async {
              return r.read(documentsRepositoryProvider).listDocuments();
            }),
          );

          return AlertDialog(
            backgroundColor: AppColors.surfaceMedium,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text(
              'Đặt lệnh lưu giữ pháp lý',
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontWeight: FontWeight.w800,
                fontSize: 16.5,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Lệnh lưu giữ (Legal Hold) ngăn chặn tài liệu bị tiêu hủy tự động hoặc theo chu kỳ định kỳ.',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Chọn tài liệu:',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      TextButton(
                        onPressed: () => setModalState(() => showManual = !showManual),
                        child: Text(
                          showManual ? 'Chọn từ danh sách' : 'Nhập UUID',
                          style: const TextStyle(fontSize: 11.5, color: AppColors.accent),
                        ),
                      ),
                    ],
                  ),
                  if (!showManual)
                    docsAsync.when(
                      loading: () => const Center(
                        child: Padding(
                          padding: EdgeInsets.all(8),
                          child: CircularProgressIndicator(color: AppColors.accent, strokeWidth: 2),
                        ),
                      ),
                      error: (err, _) => Text(
                        'Lỗi tải: $err',
                        style: const TextStyle(color: AppColors.alertRed, fontSize: 11),
                      ),
                      data: (docs) => DropdownButtonFormField<DocumentDto>(
                        dropdownColor: AppColors.surfaceMedium,
                        isExpanded: true,
                        initialValue: selectedDoc,
                        decoration: const InputDecoration(labelText: 'Tài liệu *'),
                        items: docs.map((d) {
                          return DropdownMenuItem(
                            value: d,
                            child: Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                          );
                        }).toList(),
                        onChanged: (d) => setModalState(() => selectedDoc = d),
                      ),
                    )
                  else
                    TextField(
                      controller: docIdManualController,
                      decoration: const InputDecoration(labelText: 'Mã tài liệu (UUID) *'),
                    ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: reasonController,
                    decoration: const InputDecoration(
                      labelText: 'Lý do lưu giữ *',
                      hintText: 'Ví dụ: Phục vụ thanh tra, tranh chấp pháp lý...',
                    ),
                    maxLines: 3,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Hủy', style: TextStyle(color: AppColors.textSecondary)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.alertRed),
                onPressed: () async {
                  final String docId = showManual
                      ? docIdManualController.text.trim()
                      : selectedDoc?.id ?? '';
                  final reason = reasonController.text.trim();

                  if (docId.isEmpty || reason.isEmpty) {
                    AppSnackbar.showError(context, 'Vui lòng điền đủ mã tài liệu và lý do');
                    return;
                  }

                  try {
                    await ref.read(retentionDisposalRepositoryProvider).placeHold(
                          documentId: docId,
                          reason: reason,
                        );
                    if (context.mounted) {
                      Navigator.pop(ctx);
                      ref.invalidate(retentionHoldsProvider);
                      AppSnackbar.showSuccess(context, 'Đã đặt lệnh lưu giữ thành công');
                    }
                  } on AppError catch (e) {
                    if (context.mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
                  } catch (e) {
                    if (context.mounted) AppSnackbar.showError(context, e.toString());
                  }
                },
                child: const Text('Đặt lệnh giữ', style: TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _handleReleaseHold(BuildContext context, WidgetRef ref, RetentionHoldDto hold) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceMedium,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Gỡ bỏ lệnh lưu giữ', style: TextStyle(fontWeight: FontWeight.w800)),
        content: const Text(
          'Sau khi gỡ bỏ lệnh giữ, tài liệu sẽ tuân theo chu kỳ tính hạn lưu trữ thông thường. Xác nhận?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.slackGreen),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xác nhận Gỡ', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        await ref.read(retentionDisposalRepositoryProvider).releaseHold(hold.id);
        ref.invalidate(retentionHoldsProvider);
        if (context.mounted) AppSnackbar.showSuccess(context, 'Đã gỡ bỏ lệnh giữ tài liệu');
      } on AppError catch (e) {
        if (context.mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
      } catch (e) {
        if (context.mounted) AppSnackbar.showError(context, e.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final holdsAsync = ref.watch(retentionHoldsProvider);
    final dateFormatter = DateFormat('dd/MM/yyyy HH:mm');

    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.surfaceMedium,
      onRefresh: () async => ref.invalidate(retentionHoldsProvider),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'DANH SÁCH LỆNH LƯU GIỮ',
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  letterSpacing: 0.5,
                ),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.alertRed,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => _showPlaceHoldDialog(context, ref),
                icon: const Icon(Icons.add_moderator_rounded, size: 16),
                label: const Text('Đặt lệnh giữ', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          holdsAsync.when(
            loading: () => const ShimmerCardList(count: 4),
            error: (err, _) => AppErrorWidget(
              error: err is AppError ? err : UnknownError(message: err.toString()),
              onRetry: () => ref.invalidate(retentionHoldsProvider),
            ),
            data: (holds) {
              if (holds.isEmpty) {
                return const EmptyStateWidget(
                  icon: Icons.shield_outlined,
                  title: 'Không có lệnh lưu giữ nào',
                  subtitle: 'Tất cả tài liệu đang hoạt động theo chính sách lưu trữ tiêu chuẩn.',
                );
              }

              return Column(
                children: holds.map((hold) {
                  final isReleased = hold.isReleased;
                  final color = isReleased ? AppColors.textMuted : AppColors.alertRed;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMedium,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.glassBorder),
                      boxShadow: AppShadows.cardLight,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                isReleased ? 'ĐÃ GỠ BỎ (RELEASED)' : 'ĐANG ÁP DỤNG (ACTIVE HOLD)',
                                style: TextStyle(
                                  fontFamily: 'Plus Jakarta Sans',
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: color,
                                ),
                              ),
                            ),
                            if (!isReleased)
                              TextButton.icon(
                                onPressed: () => _handleReleaseHold(context, ref, hold),
                                icon: const Icon(Icons.lock_open_rounded, size: 16, color: AppColors.slackGreen),
                                label: const Text(
                                  'Gỡ bỏ',
                                  style: TextStyle(color: AppColors.slackGreen, fontSize: 12, fontWeight: FontWeight.w700),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tài liệu: ${hold.documentId}',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Lý do: ${hold.reason}',
                          style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Text(
                              'Đặt lúc: ${dateFormatter.format(hold.placedAt.toLocal())}',
                              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                            ),
                            if (hold.releasedAt != null) ...[
                              const SizedBox(width: 8),
                              Text(
                                '· Gỡ lúc: ${dateFormatter.format(hold.releasedAt!.toLocal())}',
                                style: const TextStyle(fontSize: 11, color: AppColors.slackGreen),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ).animate().fadeIn(duration: 200.ms);
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// 2. DISPOSAL TAB
// ══════════════════════════════════════════════════════════════════════════════

class _DisposalTab extends ConsumerStatefulWidget {
  const _DisposalTab();

  @override
  ConsumerState<_DisposalTab> createState() => _DisposalTabState();
}

class _DisposalTabState extends ConsumerState<_DisposalTab> {
  bool _isChecking = false;

  Future<void> _checkEligibility() async {
    setState(() => _isChecking = true);
    try {
      final repo = ref.read(retentionDisposalRepositoryProvider);
      final res = await repo.checkEligibility();
      final evaluated = res['evaluated'] ?? 0;
      final eligible = res['eligible'] ?? (res['eligible_ids'] as List?)?.length ?? 0;

      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.surfaceMedium,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Kết quả kiểm tra thời hạn lưu trữ', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            content: Text(
              'Đã đánh giá: $evaluated hồ sơ/tài liệu.\nSố lượng đủ điều kiện tiêu hủy: $eligible.',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Đóng')),
            ],
          ),
        );
      }
    } on AppError catch (e) {
      if (mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  void _showApproveDisposalDialog() {
    final docIdController = TextEditingController();
    final reasonController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceMedium,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Phê duyệt tiêu hủy tài liệu', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Yêu cầu quyền hạn DISPOSAL_APPROVE để phê duyệt tiêu hủy tài liệu.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: docIdController,
              decoration: const InputDecoration(labelText: 'Mã tài liệu (UUID) *'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(labelText: 'Lý do phê duyệt tiêu hủy *'),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.alertRed),
            onPressed: () async {
              final docId = docIdController.text.trim();
              final reason = reasonController.text.trim();
              if (docId.isEmpty || reason.isEmpty) return;

              try {
                await ref.read(retentionDisposalRepositoryProvider).approveDisposal(
                      documentId: docId,
                      reason: reason,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
                ref.invalidate(disposalApprovalsProvider);
                if (mounted) {
                  AppSnackbar.showSuccess(context, 'Đã phê duyệt tiêu hủy');
                }
              } on AppError catch (e) {
                if (mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
              } catch (e) {
                if (mounted) AppSnackbar.showError(context, e.toString());
              }
            },
            child: const Text('Phê duyệt', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showExecuteDisposalDialog() {
    final docIdController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceMedium,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Thực thi tiêu hủy an toàn', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16.5, color: AppColors.alertRed)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'CẢNH BÁO: Dữ liệu và các phiên bản của tài liệu trên lưu trữ sẽ bị xóa vĩnh viễn không thể khôi phục.',
              style: TextStyle(fontSize: 12.5, color: AppColors.alertRed, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: docIdController,
              decoration: const InputDecoration(labelText: 'Mã tài liệu cần xóa (UUID) *'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Hủy')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.alertRed),
            onPressed: () async {
              final docId = docIdController.text.trim();
              if (docId.isEmpty) return;

              try {
                final res = await ref.read(retentionDisposalRepositoryProvider).executeDisposal(documentId: docId);
                if (ctx.mounted) Navigator.pop(ctx);
                ref.invalidate(disposalApprovalsProvider);
                if (mounted) {
                  AppSnackbar.showSuccess(context, 'Đã tiêu hủy tài liệu. Trạng thái: ${res['status'] ?? 'DISPOSED'}');
                }
              } on AppError catch (e) {
                if (mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
              } catch (e) {
                if (mounted) AppSnackbar.showError(context, e.toString());
              }
            },
            child: const Text('Thực thi xóa vĩnh viễn', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final approvalsAsync = ref.watch(disposalApprovalsProvider);
    final user = ref.watch(currentUserProvider);
    final canApprove = user?.capabilities.contains('DISPOSAL_APPROVE') ?? false;
    final dateFormatter = DateFormat('dd/MM/yyyy HH:mm');

    return RefreshIndicator(
      color: AppColors.primary,
      backgroundColor: AppColors.surfaceMedium,
      onRefresh: () async => ref.invalidate(disposalApprovalsProvider),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
        children: [
          // ── Actions Header Card ─────────────────────────────────────
          GlassCard(
            padding: const EdgeInsets.all(16),
            borderRadius: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Công cụ tiêu hủy tài liệu',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Thực hiện kiểm tra tự động các tài liệu quá hạn hoặc phê duyệt xóa theo quy trình pháp lý.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: AppColors.accent),
                      onPressed: _isChecking ? null : _checkEligibility,
                      icon: _isChecking
                          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.rule_rounded, size: 16),
                      label: const Text('Kiểm tra thời hạn', style: TextStyle(fontSize: 12)),
                    ),
                    if (canApprove) ...[
                      FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: AppColors.warningOrange),
                        onPressed: _showApproveDisposalDialog,
                        icon: const Icon(Icons.check_box_outlined, size: 16),
                        label: const Text('Phê duyệt tiêu hủy', style: TextStyle(fontSize: 12)),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.alertRed),
                          foregroundColor: AppColors.alertRed,
                        ),
                        onPressed: _showExecuteDisposalDialog,
                        icon: const Icon(Icons.delete_forever_rounded, size: 16),
                        label: const Text('Thực thi tiêu hủy', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          const Text(
            'LỊCH SỬ PHÊ DUYỆT TIÊU HỦY',
            style: TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontWeight: FontWeight.w800,
              fontSize: 12.5,
              color: AppColors.textSecondary,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 10),

          approvalsAsync.when(
            loading: () => const ShimmerCardList(count: 3),
            error: (err, _) => AppErrorWidget(
              error: err is AppError ? err : UnknownError(message: err.toString()),
              onRetry: () => ref.invalidate(disposalApprovalsProvider),
            ),
            data: (approvals) {
              if (approvals.isEmpty) {
                return const EmptyStateWidget(
                  icon: Icons.history_edu_rounded,
                  title: 'Chưa có phê duyệt tiêu hủy nào',
                  subtitle: 'Các lượt phê duyệt tiêu hủy tài liệu sẽ được lưu giữ tại đây.',
                );
              }

              return Column(
                children: approvals.map((app) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMedium,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.glassBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Tài liệu ID: ${app.documentId}',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textPrimary),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.slackGreen.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text('ĐÃ PHÊ DUYỆT', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: AppColors.slackGreen)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text('Lý do: ${app.reason}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        const SizedBox(height: 4),
                        Text('Thời điểm: ${dateFormatter.format(app.approvedAt.toLocal())}', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                      ],
                    ),
                  ).animate().fadeIn(duration: 200.ms);
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
