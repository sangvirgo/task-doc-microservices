// lib/features/records/transfer_package_detail_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/errors/app_error.dart';
import '../../core/models/record_model.dart';
import '../../shared/app_theme.dart';
import '../../shared/widgets/app_snackbar.dart';
import '../../shared/widgets/decorative_patterns.dart';
import '../../shared/widgets/error_widget.dart';
import '../../shared/widgets/loading_widget.dart';
import 'records_repository.dart';

final transferPackageDetailProvider =
    FutureProvider.autoDispose.family<TransferPackageDto, String>((ref, id) async {
  return ref.read(recordsRepositoryProvider).getPackage(id);
});

class TransferPackageDetailScreen extends ConsumerStatefulWidget {
  const TransferPackageDetailScreen({super.key, required this.packageId});

  final String packageId;

  @override
  ConsumerState<TransferPackageDetailScreen> createState() =>
      _TransferPackageDetailScreenState();
}

class _TransferPackageDetailScreenState
    extends ConsumerState<TransferPackageDetailScreen> {
  bool _isLoading = false;

  Color _getStatusColor(TransferPackageStatus status) => switch (status) {
        TransferPackageStatus.draft => AppColors.textSecondary,
        TransferPackageStatus.submitted => AppColors.infoBlue,
        TransferPackageStatus.receivedChecking => AppColors.warningOrange,
        TransferPackageStatus.accepted => AppColors.slackGreen,
        TransferPackageStatus.rejected => AppColors.alertRed,
        TransferPackageStatus.archived => AppColors.primaryBright,
      };

  Future<void> _submitPackage(TransferPackageDto pkg) async {
    setState(() => _isLoading = true);
    try {
      await ref.read(recordsRepositoryProvider).submitPackage(pkg.id);
      ref.invalidate(transferPackageDetailProvider(widget.packageId));
      if (mounted) AppSnackbar.showSuccess(context, 'Đã nộp gói chuyển giao');
    } on AppError catch (e) {
      if (mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _receivePackage(TransferPackageDto pkg) async {
    setState(() => _isLoading = true);
    try {
      await ref.read(recordsRepositoryProvider).receivePackage(pkg.id);
      ref.invalidate(transferPackageDetailProvider(widget.packageId));
      if (mounted) AppSnackbar.showSuccess(context, 'Đã tiếp nhận kiểm tra gói hồ sơ');
    } on AppError catch (e) {
      if (mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _acceptPackage(TransferPackageDto pkg) async {
    setState(() => _isLoading = true);
    try {
      await ref.read(recordsRepositoryProvider).acceptPackage(pkg.id);
      ref.invalidate(transferPackageDetailProvider(widget.packageId));
      if (mounted) AppSnackbar.showSuccess(context, 'Đã chấp nhận gói hồ sơ chuyển giao');
    } on AppError catch (e) {
      if (mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showRejectDialog(TransferPackageDto pkg) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceMedium,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Từ chối gói hồ sơ',
          style: TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Vui lòng nhập lý do từ chối để người nộp biết và hoàn thiện lại hồ sơ:',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Lý do từ chối *',
                hintText: 'Ví dụ: Thiếu văn bản phê duyệt...',
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.alertRed),
            onPressed: () {
              if (reasonController.text.trim().isEmpty) return;
              Navigator.pop(ctx, true);
            },
            child: const Text('Từ chối', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _isLoading = true);
      try {
        await ref
            .read(recordsRepositoryProvider)
            .rejectPackage(pkg.id, reasonController.text.trim());
        ref.invalidate(transferPackageDetailProvider(widget.packageId));
        if (mounted) AppSnackbar.showSuccess(context, 'Đã từ chối gói hồ sơ');
      } on AppError catch (e) {
        if (mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
      } catch (e) {
        if (mounted) AppSnackbar.showError(context, e.toString());
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _archivePackage(TransferPackageDto pkg) async {
    setState(() => _isLoading = true);
    try {
      await ref.read(recordsRepositoryProvider).archivePackage(pkg.id);
      ref.invalidate(transferPackageDetailProvider(widget.packageId));
      if (mounted) AppSnackbar.showSuccess(context, 'Đã đưa gói hồ sơ vào lưu trữ vĩnh viễn');
    } on AppError catch (e) {
      if (mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pkgAsync = ref.watch(transferPackageDetailProvider(widget.packageId));
    final currentUser = ref.watch(currentUserProvider);
    final isReceiver = currentUser?.capabilities.contains('ARCHIVE_RECEIVE') ?? false;
    final isSubmitterRole = currentUser?.capabilities.contains('ARCHIVE_SUBMIT') ?? false;
    final dateFormatter = DateFormat('dd/MM/yyyy HH:mm:ss');

    return Scaffold(
      backgroundColor: AppColors.surfaceDarkest,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceDark,
        title: const Text(
          'Chi tiết gói chuyển giao',
          style: TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontWeight: FontWeight.w800,
            fontSize: 17,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(transferPackageDetailProvider(widget.packageId)),
            tooltip: 'Làm mới',
          ),
        ],
      ),
      body: DotGridBackground(
        child: pkgAsync.when(
          loading: () => const ShimmerCardList(count: 4),
          error: (err, _) => AppErrorWidget(
            error: err is AppError ? err : UnknownError(message: err.toString()),
            onRetry: () => ref.invalidate(transferPackageDetailProvider(widget.packageId)),
          ),
          data: (pkg) {
            final color = _getStatusColor(pkg.status);

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              children: [
                // ── Status Overview Card ──────────────────────────────
                GlassCard(
                  padding: const EdgeInsets.all(18),
                  borderRadius: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: color.withValues(alpha: 0.35)),
                            ),
                            child: Icon(Icons.inventory_2_rounded, color: color, size: 24),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Gói hồ sơ #${pkg.id.length > 8 ? pkg.id.substring(0, 8) : pkg.id}',
                                  style: const TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    fontWeight: FontWeight.w800,
                                    fontSize: 17,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    pkg.status.displayLabel.toUpperCase(),
                                    style: TextStyle(
                                      fontFamily: 'Plus Jakarta Sans',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: color,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (pkg.rejectionReason != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.alertRed.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.alertRed.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.error_outline_rounded, color: AppColors.alertRed, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Lý do từ chối: ${pkg.rejectionReason}',
                                  style: const TextStyle(
                                    color: AppColors.alertRed,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      const Divider(color: AppColors.divider, height: 1),
                      const SizedBox(height: 10),
                      _detailRow('Mã gói', pkg.id),
                      _detailRow('Mã hồ sơ', pkg.recordId),
                      _detailRow('Người nộp', pkg.submitterId ?? 'Chưa xác định'),
                      _detailRow('Ngày tạo', dateFormatter.format(pkg.createdAt.toLocal())),
                      _detailRow('Cập nhật', dateFormatter.format(pkg.updatedAt.toLocal())),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // ── Associated Record Card ────────────────────────────
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMedium,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.glassBorder),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.folder_special_rounded, color: AppColors.primary, size: 20),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hồ sơ lưu trữ liên kết',
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontWeight: FontWeight.w800,
                                fontSize: 13.5,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Xem danh sách tài liệu gốc trong hồ sơ này',
                              style: TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                      FilledButton.tonal(
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        ),
                        onPressed: () => context.push('/records/${pkg.recordId}'),
                        child: const Text('Xem hồ sơ', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // ── Action Buttons ────────────────────────────────────
                if (pkg.status == TransferPackageStatus.draft &&
                    (isSubmitterRole || pkg.submitterId == currentUser?.id)) ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _isLoading ? null : () => _submitPackage(pkg),
                      icon: const Icon(Icons.send_rounded, color: Colors.white),
                      label: const Text(
                        'Nộp gói chuyển giao (Submit)',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: Colors.white),
                      ),
                    ),
                  ),
                ] else if (pkg.status == TransferPackageStatus.submitted && isReceiver) ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.warningOrange,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _isLoading ? null : () => _receivePackage(pkg),
                      icon: const Icon(Icons.mark_email_read_rounded, color: Colors.white),
                      label: const Text(
                        'Tiếp nhận kiểm tra (Receive & Check)',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: Colors.white),
                      ),
                    ),
                  ),
                ] else if (pkg.status == TransferPackageStatus.receivedChecking && isReceiver) ...[
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.successGreen,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _isLoading ? null : () => _acceptPackage(pkg),
                          icon: const Icon(Icons.check_circle_rounded, color: Colors.white),
                          label: const Text(
                            'Chấp nhận',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: Colors.white),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.alertRed,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          onPressed: _isLoading ? null : () => _showRejectDialog(pkg),
                          icon: const Icon(Icons.cancel_rounded, color: Colors.white),
                          label: const Text(
                            'Từ chối',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),
                ] else if (pkg.status == TransferPackageStatus.accepted && isReceiver) ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBright,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _isLoading ? null : () => _archivePackage(pkg),
                      icon: const Icon(Icons.archive_rounded, color: Colors.white),
                      label: const Text(
                        'Lưu trữ vĩnh viễn (Archive)',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 12,
                color: AppColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 12,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
