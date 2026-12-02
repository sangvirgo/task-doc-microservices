// lib/features/grants/grant_list_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/errors/app_error.dart';
import '../../core/models/grant_model.dart';
import '../../shared/app_theme.dart';
import '../../shared/widgets/app_snackbar.dart';
import '../../shared/widgets/decorative_patterns.dart';
import '../../shared/widgets/empty_state_widget.dart';
import '../../shared/widgets/error_widget.dart';
import '../../shared/widgets/loading_widget.dart';
import 'grants_repository.dart';

final receivedGrantsProvider = FutureProvider.autoDispose<List<GrantDto>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  return ref.read(grantsRepositoryProvider).listGrants(actorId: user.id);
});

final issuedGrantsProvider = FutureProvider.autoDispose<List<GrantDto>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  return ref.read(grantsRepositoryProvider).listGrants(grantorId: user.id);
});

class GrantListScreen extends ConsumerStatefulWidget {
  const GrantListScreen({super.key});

  @override
  ConsumerState<GrantListScreen> createState() => _GrantListScreenState();
}

class _GrantListScreenState extends ConsumerState<GrantListScreen>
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
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.vpn_key_rounded,
                color: AppColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Phân quyền tài liệu',
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontWeight: FontWeight.w800,
                    fontSize: 17.5,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
                Text(
                  'Quyền truy cập & Ủy quyền',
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
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.primary,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textMuted,
          labelStyle: const TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
          tabs: const [
            Tab(
              icon: Icon(Icons.download_done_rounded, size: 18),
              text: 'Quyền nhận được',
            ),
            Tab(
              icon: Icon(Icons.outbox_rounded, size: 18),
              text: 'Quyền đã cấp',
            ),
          ],
        ),
      ),
      body: DotGridBackground(
        child: TabBarView(
          controller: _tabController,
          children: [
            _GrantListView(
              provider: receivedGrantsProvider,
              isReceivedTab: true,
            ),
            _GrantListView(
              provider: issuedGrantsProvider,
              isReceivedTab: false,
            ),
          ],
        ),
      ),
    );
  }
}

class _GrantListView extends ConsumerWidget {
  const _GrantListView({
    required this.provider,
    required this.isReceivedTab,
  });

  final AutoDisposeFutureProvider<List<GrantDto>> provider;
  final bool isReceivedTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final grantsAsync = ref.watch(provider);

    return grantsAsync.when(
      loading: () => const ShimmerCardList(count: 6),
      error: (err, _) => AppErrorWidget(
        error: err is AppError ? err : UnknownError(message: err.toString()),
        onRetry: () => ref.invalidate(provider),
      ),
      data: (grants) {
        final activeCount = grants.where((g) => g.isActive).length;
        final revokedCount = grants.where((g) => g.status == 'REVOKED').length;
        final expiredCount = grants.where((g) => g.isExpired).length;

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async => ref.invalidate(provider),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            children: [
              // ── Summary statistics row ─────────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: _StatChip(
                      label: 'Đang hiệu lực',
                      count: activeCount,
                      color: AppColors.successGreen,
                      icon: Icons.check_circle_outline_rounded,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatChip(
                      label: 'Đã thu hồi',
                      count: revokedCount,
                      color: AppColors.alertRed,
                      icon: Icons.cancel_outlined,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _StatChip(
                      label: 'Đã hết hạn',
                      count: expiredCount,
                      color: AppColors.warningOrange,
                      icon: Icons.timer_off_outlined,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              if (grants.isEmpty)
                EmptyStateWidget(
                  icon: Icons.vpn_key_outlined,
                  title: isReceivedTab
                      ? 'Chưa có quyền tài liệu nào'
                      : 'Bạn chưa cấp quyền nào',
                  subtitle: isReceivedTab
                      ? 'Khi người khác ủy quyền hoặc chia sẻ tài liệu trong nhiệm vụ, các quyền sẽ xuất hiện tại đây.'
                      : 'Các quyền do bạn tạo hoặc chuyển tiếp trong nhiệm vụ sẽ được quản lý tại đây.',
                )
              else
                ...grants.map((grant) => _GrantCard(
                      grant: grant,
                      isReceivedTab: isReceivedTab,
                      onRefresh: () => ref.invalidate(provider),
                    )),
            ],
          ),
        );
      },
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.label,
    required this.count,
    required this.color,
    required this.icon,
  });

  final String label;
  final int count;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceMedium,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
        boxShadow: AppShadows.cardLight,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Text(
                count.toString(),
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textMuted,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _GrantCard extends ConsumerWidget {
  const _GrantCard({
    required this.grant,
    required this.isReceivedTab,
    required this.onRefresh,
  });

  final GrantDto grant;
  final bool isReceivedTab;
  final VoidCallback onRefresh;

  String _formatDate(DateTime dt) {
    return DateFormat('dd/MM/yyyy HH:mm').format(dt.toLocal());
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'ACTIVE':
        return AppColors.successGreen;
      case 'REVOKED':
        return AppColors.alertRed;
      case 'EXPIRED':
        return AppColors.warningOrange;
      default:
        return AppColors.textMuted;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'ACTIVE':
        return 'Đang hoạt động';
      case 'REVOKED':
        return 'Đã thu hồi';
      case 'EXPIRED':
        return 'Đã hết hạn';
      default:
        return status;
    }
  }

  Future<void> _handleRevoke(BuildContext context, WidgetRef ref) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceMedium,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Thu hồi quyền truy cập',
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
              'Hành động này sẽ ngay lập tức tước toàn bộ quyền và hủy các nhánh ủy quyền con phụ thuộc.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Lý do thu hồi (tùy chọn)',
                hintText: 'Ví dụ: Hoàn thành nhiệm vụ sớm...',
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
            child: const Text('Thu hồi ngay', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        await ref.read(grantsRepositoryProvider).revokeGrant(
              grant.id,
              reason: reasonController.text.trim().isEmpty ? null : reasonController.text.trim(),
            );
        if (context.mounted) {
          AppSnackbar.showSuccess(context, 'Đã thu hồi quyền truy cập.');
          onRefresh();
        }
      } on AppError catch (e) {
        if (context.mounted) {
          AppSnackbar.showError(context, errorDisplayMessage(e));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusColor = _statusColor(grant.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceMedium,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.glassBorder),
        boxShadow: AppShadows.cardLight,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => context.push('/grants/${grant.id}'),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Header: Resource info & Status badge ───────────────
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.description_rounded,
                        size: 20,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            grant.documentTitle?.isNotEmpty == true
                                ? grant.documentTitle!
                                : (grant.resourceType == 'DOCUMENT'
                                    ? 'Tài liệu ${grant.resourceId.substring(0, grant.resourceId.length > 8 ? 8 : grant.resourceId.length)}...'
                                    : '${grant.resourceType}: ${grant.resourceId}'),
                            style: const TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                              color: AppColors.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Mã tài nguyên: ${grant.resourceId.substring(0, grant.resourceId.length > 8 ? 8 : grant.resourceId.length)}...',
                            style: const TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 11.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: statusColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            _statusLabel(grant.status),
                            style: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // ── Permissions Chips ───────────────────────────────────
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: grant.permissions.map((perm) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
                      ),
                      child: Text(
                        GrantDto.formatPermissionShort(perm),
                        style: const TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                const Divider(height: 1, color: AppColors.divider),
                const SizedBox(height: 10),

                // ── Expiry & Timings ────────────────────────────────────
                Row(
                  children: [
                    const Icon(Icons.schedule_rounded, size: 14, color: AppColors.textMuted),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Hiệu lực đến: ${_formatDate(grant.effectiveExpiresAt)}',
                        style: const TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    if (grant.parentGrantId != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Ủy quyền con',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.accentDeep,
                          ),
                        ),
                      ),
                  ],
                ),

                // ── Actions Footer ──────────────────────────────────────
                if (grant.isActive) ...[
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: () => context.push('/grants/${grant.id}'),
                        icon: const Icon(Icons.forward_rounded, size: 14),
                        label: const Text('Ủy quyền tiếp', style: TextStyle(fontSize: 11.5)),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          side: BorderSide(color: AppColors.alertRed.withValues(alpha: 0.4)),
                          foregroundColor: AppColors.alertRed,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: () => _handleRevoke(context, ref),
                        icon: const Icon(Icons.cancel_rounded, size: 14),
                        label: const Text('Thu hồi', style: TextStyle(fontSize: 11.5)),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ).animate().fadeIn(duration: 200.ms);
  }
}
