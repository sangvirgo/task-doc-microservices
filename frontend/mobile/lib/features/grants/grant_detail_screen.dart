// lib/features/grants/grant_detail_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/errors/app_error.dart';
import '../../core/models/grant_model.dart';
import '../../core/models/user_model.dart';
import '../../shared/app_theme.dart';
import '../../shared/widgets/app_snackbar.dart';
import '../../shared/widgets/decorative_patterns.dart';
import '../../shared/widgets/error_widget.dart';
import '../../shared/widgets/loading_widget.dart';
import '../admin/admin_repository.dart';
import 'grants_repository.dart';

final grantDetailProvider =
    FutureProvider.autoDispose.family<GrantDto, String>((ref, id) async {
  return ref.read(grantsRepositoryProvider).getGrant(id);
});

class GrantDetailScreen extends ConsumerStatefulWidget {
  const GrantDetailScreen({super.key, required this.grantId});

  final String grantId;

  @override
  ConsumerState<GrantDetailScreen> createState() => _GrantDetailScreenState();
}

class _GrantDetailScreenState extends ConsumerState<GrantDetailScreen> {
  final _actorIdController = TextEditingController();
  final Set<String> _selectedPermissions = {};
  bool _isDelegating = false;
  bool _isRevoking = false;

  @override
  void dispose() {
    _actorIdController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return 'Chưa thu hồi';
    return DateFormat('dd/MM/yyyy HH:mm:ss').format(dt.toLocal());
  }

  Future<void> _handleDelegate(GrantDto grant) async {
    final actorId = _actorIdController.text.trim();
    if (actorId.isEmpty) {
      AppSnackbar.showError(context, 'Vui lòng nhập mã hoặc chọn người nhận quyền.');
      return;
    }

    setState(() => _isDelegating = true);
    try {
      final perms = _selectedPermissions.isNotEmpty
          ? _selectedPermissions.toList()
          : grant.permissions;

      await ref.read(grantsRepositoryProvider).delegateGrant(
            grant.id,
            actorId: actorId,
            permissions: perms,
          );

      ref.invalidate(grantDetailProvider(widget.grantId));
      if (mounted) {
        AppSnackbar.showSuccess(context, 'Đã chuyển tiếp quyền thành công.');
        _actorIdController.clear();
        _selectedPermissions.clear();
      }
    } on AppError catch (e) {
      if (mounted) {
        AppSnackbar.showError(context, errorDisplayMessage(e));
      }
    } finally {
      if (mounted) setState(() => _isDelegating = false);
    }
  }

  Future<void> _handleRevoke(GrantDto grant) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceMedium,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Xác nhận thu hồi quyền',
          style: TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontWeight: FontWeight.w800,
            fontSize: 17,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Thu hồi quyền này sẽ đồng thời thu hồi mọi quyền ủy quyền con phát sinh từ nó.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Lý do thu hồi (tùy chọn)',
                hintText: 'Ví dụ: Hết thời gian làm việc...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.alertRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Thu hồi', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _isRevoking = true);
      try {
        await ref.read(grantsRepositoryProvider).revokeGrant(
              grant.id,
              reason: reasonController.text.trim().isEmpty
                  ? null
                  : reasonController.text.trim(),
            );
        ref.invalidate(grantDetailProvider(widget.grantId));
        if (mounted) {
          AppSnackbar.showSuccess(context, 'Đã thu hồi quyền thành công.');
        }
      } on AppError catch (e) {
        if (mounted) {
          AppSnackbar.showError(context, errorDisplayMessage(e));
        }
      } finally {
        if (mounted) setState(() => _isRevoking = false);
      }
    }
  }

  Future<void> _showMemberPicker() async {
    try {
      final members =
          await ref.read(adminRepositoryProvider).listMemberDirectory();
      if (!mounted) return;

      final selected = await showModalBottomSheet<UserDto>(
        context: context,
        backgroundColor: AppColors.surfaceMedium,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (ctx) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Chọn thành viên nhận quyền',
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontWeight: FontWeight.w800,
                  fontSize: 16.5,
                ),
              ),
              const SizedBox(height: 12),
              if (members.isEmpty)
                const Text('Không có thành viên khả dụng.')
              else
                ...members.map(
                  (m) => ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.surfaceLight,
                      child: Icon(Icons.person_rounded, color: AppColors.primary, size: 20),
                    ),
                    title: Text(m.email, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(m.id, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                    onTap: () => Navigator.pop(ctx, m),
                  ),
                ),
            ],
          ),
        ),
      );

      if (selected != null) {
        _actorIdController.text = selected.id;
      }
    } catch (_) {
      // Manual input fallback
    }
  }

  @override
  Widget build(BuildContext context) {
    final grantAsync = ref.watch(grantDetailProvider(widget.grantId));

    return Scaffold(
      backgroundColor: AppColors.surfaceDarkest,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceDark,
        title: const Text(
          'Chi tiết quyền tài liệu',
          style: TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontWeight: FontWeight.w800,
            fontSize: 17,
          ),
        ),
      ),
      body: DotGridBackground(
        child: grantAsync.when(
          loading: () => const ShimmerCardList(count: 4),
          error: (err, _) => AppErrorWidget(
            error: err is AppError ? err : UnknownError(message: err.toString()),
            onRetry: () => ref.invalidate(grantDetailProvider(widget.grantId)),
          ),
          data: (grant) {
            final isActive = grant.isActive;

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
              children: [
                // ── Detail Card ──────────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMedium,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.glassBorder),
                    boxShadow: AppShadows.cardLight,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              grant.documentTitle?.isNotEmpty == true
                                  ? grant.documentTitle!
                                  : 'Tài nguyên: ${grant.resourceType}',
                              style: const TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                                color: AppColors.textPrimary,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: (isActive ? AppColors.successGreen : AppColors.alertRed)
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              grant.status,
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontWeight: FontWeight.w800,
                                fontSize: 11.5,
                                color: isActive ? AppColors.successGreen : AppColors.alertRed,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (grant.documentTitle?.isNotEmpty == true)
                        _detailRow('Tên tài liệu', grant.documentTitle!),
                      _detailRow('Loại tài nguyên', grant.resourceType),
                      _detailRow('Mã tài nguyên', grant.resourceId),
                      _detailRow('Mã nhiệm vụ', grant.taskId),
                      _detailRow('Người cấp', grant.grantorId),
                      _detailRow('Người nhận', grant.actorId),
                      _detailRow('Thời hạn yêu cầu', _formatDate(grant.expiresAt)),
                      _detailRow('Hiệu lực thực tế', _formatDate(grant.effectiveExpiresAt)),
                      _detailRow('Thời điểm thu hồi', _formatDate(grant.revokedAt)),
                      _detailRow('Quyền gốc (Parent)', grant.parentGrantId ?? 'Không có (Quyền gốc)'),
                      const SizedBox(height: 12),
                      const Text(
                        'Các quyền được cấp:',
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: grant.permissions.map((p) {
                          return Chip(
                            backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                            side: BorderSide(color: AppColors.primary.withValues(alpha: 0.25)),
                            label: Text(
                              GrantDto.formatPermission(p),
                              style: const TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                                color: AppColors.primary,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ── Delegation Action Card ───────────────────────────
                if (isActive) ...[
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMedium,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.glassBorder),
                      boxShadow: AppShadows.cardLight,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Chuyển tiếp quyền (Ủy quyền)',
                          style: TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Ủy quyền một phần hoặc toàn bộ quyền cho thành viên khác trong cùng nhiệm vụ.',
                          style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _actorIdController,
                                decoration: const InputDecoration(
                                  labelText: 'Mã người nhận (User UUID) *',
                                  hintText: 'Nhập UUID hoặc chọn...',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.filledTonal(
                              onPressed: _showMemberPicker,
                              icon: const Icon(Icons.people_outline_rounded),
                              tooltip: 'Chọn từ danh bạ',
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Chọn quyền muốn chuyển tiếp (Mặc định toàn bộ):',
                          style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: grant.permissions.map((p) {
                            final isChecked = _selectedPermissions.contains(p);
                            return FilterChip(
                              label: Text(GrantDto.formatPermission(p)),
                              selected: isChecked,
                              onSelected: (selected) {
                                setState(() {
                                  if (selected) {
                                    _selectedPermissions.add(p);
                                  } else {
                                    _selectedPermissions.remove(p);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed: _isDelegating ? null : () => _handleDelegate(grant),
                            icon: _isDelegating
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Icon(Icons.send_rounded, size: 18),
                            label: const Text('Thực hiện ủy quyền'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Revoke Action ─────────────────────────────────
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: const BorderSide(color: AppColors.alertRed),
                        foregroundColor: AppColors.alertRed,
                      ),
                      onPressed: _isRevoking ? null : () => _handleRevoke(grant),
                      icon: _isRevoking
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.alertRed),
                            )
                          : const Icon(Icons.cancel_rounded),
                      label: const Text('Thu hồi toàn bộ quyền này'),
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
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
