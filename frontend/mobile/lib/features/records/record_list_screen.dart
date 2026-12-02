// lib/features/records/record_list_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/errors/app_error.dart';
import '../../core/models/record_model.dart';
import '../../core/models/document_model.dart';
import '../../shared/app_theme.dart';
import '../../shared/widgets/decorative_patterns.dart';
import '../../shared/widgets/empty_state_widget.dart';
import '../../shared/widgets/error_widget.dart';
import '../../shared/widgets/loading_widget.dart';
import '../../shared/widgets/app_snackbar.dart';
import '../documents/document_list_screen.dart';
import '../documents/documents_repository.dart';
import 'records_repository.dart';
import 'retention_disposal_repository.dart';

// ── Providers ──────────────────────────────────────────────────────────────

final recordListProvider = FutureProvider<List<RecordDto>>((ref) async {
  final repo = ref.read(recordsRepositoryProvider);
  final user = ref.watch(currentUserProvider);
  return repo.listRecords(creatorId: user?.id);
});

final transferPackageListProvider =
    FutureProvider<List<TransferPackageDto>>((ref) async {
  final repo = ref.read(recordsRepositoryProvider);
  final user = ref.watch(currentUserProvider);
  return repo.listTransferPackages(submitterId: user?.id);
});

final recordDetailProvider =
    FutureProvider.family<RecordDto, String>((ref, id) async {
  return ref.read(recordsRepositoryProvider).getRecord(id);
});

// ── Screen ─────────────────────────────────────────────────────────────────

class RecordListScreen extends ConsumerStatefulWidget {
  const RecordListScreen({super.key});

  @override
  ConsumerState<RecordListScreen> createState() =>
      _RecordListScreenState();
}

class _RecordListScreenState extends ConsumerState<RecordListScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showCreateRecordSheet(BuildContext context, WidgetRef ref) {
    final titleController = TextEditingController();
    final descController = TextEditingController();

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceMedium,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Tạo hồ sơ',
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Tiêu đề *'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descController,
                decoration: const InputDecoration(labelText: 'Mô tả (Tùy chọn)'),
                maxLines: 3,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (titleController.text.trim().isEmpty) return;
                    try {
                      await ref.read(recordsRepositoryProvider).createRecord(
                            title: titleController.text.trim(),
                            description: descController.text.trim(),
                          );
                      if (context.mounted) {
                        Navigator.pop(context);
                        ref.invalidate(recordListProvider);
                        AppSnackbar.showSuccess(context, 'Tạo hồ sơ thành công');
                      }
                    } catch (e) {
                      if (context.mounted) {
                        AppSnackbar.showError(context, e.toString());
                      }
                    }
                  },
                  child: const Text('Tạo mới'),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Future<void> _checkRetentionEligibility(BuildContext context) async {
    try {
      AppSnackbar.showSuccess(context, 'Đang bắt đầu kiểm tra thời hạn lưu trữ...');
      final repo = ref.read(retentionDisposalRepositoryProvider);
      final res = await repo.checkEligibility();
      final evaluated = res['evaluated'] ?? 0;
      final eligible = res['eligible'] ?? 0;
      if (context.mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: AppColors.surfaceMedium,
            title: const Text(
              'Kiểm tra lưu trữ hoàn tất',
              style: TextStyle(color: AppColors.textPrimary),
            ),
            content: Text(
              'Đã đánh giá: $evaluated hồ sơ/tài liệu.\nSố lượng đủ điều kiện tiêu hủy: $eligible.',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Đồng ý'),
              ),
            ],
          ),
        );
      }
    } on AppError catch (e) {
      if (context.mounted) {
        AppSnackbar.showError(context, errorDisplayMessage(e));
      }
    } catch (e) {
      if (context.mounted) {
        AppSnackbar.showError(context, e.toString());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceDarkest,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceDark,
        actions: [
          if (ref.watch(currentUserProvider)?.capabilities.contains('DISPOSAL_APPROVE') == true ||
              ref.watch(currentUserProvider)?.capabilities.contains('ARCHIVE_RECEIVE') == true)
            IconButton(
              icon: const Icon(Icons.gavel_rounded, color: AppColors.alertRed),
              tooltip: 'Lưu giữ & Tiêu hủy',
              onPressed: () => context.push('/retention-disposal'),
            ),
          if (ref.watch(currentUserProvider)?.capabilities.contains('DISPOSAL_APPROVE') == true)
            IconButton(
              icon: const Icon(Icons.analytics_outlined, color: AppColors.accent),
              tooltip: 'Kiểm tra lưu trữ',
              onPressed: () => _checkRetentionEligibility(context),
            ),
          const SizedBox(width: 8),
        ],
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
                  color: AppColors.slackGreen,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'kho-hồ-sơ',
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontWeight: FontWeight.w800,
                    fontSize: 17.5,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
                Text(
                  'Lưu trữ & Chuyển giao số',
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
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border, width: 1),
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                gradient: AppGradients.primaryButton,
                borderRadius: BorderRadius.circular(10),
                boxShadow: AppShadows.primaryGlow,
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              dividerColor: Colors.transparent,
              labelColor: Colors.white,
              unselectedLabelColor: AppColors.textSecondary,
              labelStyle: const TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
              ),
              unselectedLabelStyle: const TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
              tabs: const [
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.folder_special_rounded, size: 17),
                      SizedBox(width: 6),
                      Text('Hồ sơ'),
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.inventory_2_rounded, size: 17),
                      SizedBox(width: 6),
                      Text('Gói hồ sơ'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: _tabController.index == 0
          ? FloatingActionButton(
              onPressed: () => _showCreateRecordSheet(context, ref),
              backgroundColor: AppColors.accent,
              child: const Icon(Icons.add, color: Colors.white),
            )
          : null,
      body: DotGridBackground(
        child: TabBarView(
          controller: _tabController,
          children: [
            _RecordsTab(),
            _TransferPackagesTab(),
          ],
        ),
      ),
    );
  }
}

// ── Records Tab ────────────────────────────────────────────────────────────

class _RecordsTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recordsAsync = ref.watch(recordListProvider);

    return RefreshIndicator(
      color: AppColors.accent,
      backgroundColor: AppColors.surfaceMedium,
      onRefresh: () async => ref.invalidate(recordListProvider),
      child: recordsAsync.when(
        loading: () => const ShimmerCardList(count: 6),
        error: (err, _) => AppErrorWidget(
          error:
              err is AppError ? err : UnknownError(message: err.toString()),
          onRetry: () => ref.invalidate(recordListProvider),
        ),
        data: (records) {
          if (records.isEmpty) {
            return const EmptyStateWidget(
              icon: Icons.inventory_rounded,
              title: 'Không tìm thấy hồ sơ',
              subtitle: 'Hồ sơ lưu trữ sẽ được liệt kê trong kho này.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.only(top: 12, bottom: 100),
            itemCount: records.length,
            itemBuilder: (_, i) => _RecordCard(record: records[i])
                .animate()
                .fadeIn(delay: Duration(milliseconds: i * 35), duration: 250.ms),
          );
        },
      ),
    );
  }
}

// ── Transfer Packages Tab ──────────────────────────────────────────────────

class _TransferPackagesTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final packagesAsync = ref.watch(transferPackageListProvider);

    return RefreshIndicator(
      color: AppColors.accent,
      backgroundColor: AppColors.surfaceMedium,
      onRefresh: () async => ref.invalidate(transferPackageListProvider),
      child: packagesAsync.when(
        loading: () => const ShimmerCardList(count: 6),
        error: (err, _) => AppErrorWidget(
          error:
              err is AppError ? err : UnknownError(message: err.toString()),
          onRetry: () => ref.invalidate(transferPackageListProvider),
        ),
        data: (packages) {
          if (packages.isEmpty) {
            return const EmptyStateWidget(
              icon: Icons.unarchive_outlined,
              title: 'Không có gói chuyển giao',
              subtitle: 'Các gói chuyển giao để nộp hồ sơ sẽ xuất hiện ở đây.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.only(top: 12, bottom: 100),
            itemCount: packages.length,
            itemBuilder: (_, i) =>
                _TransferPackageCard(pkg: packages[i])
                    .animate()
                    .fadeIn(delay: Duration(milliseconds: i * 35), duration: 250.ms),
          );
        },
      ),
    );
  }
}

// ── Record Card ────────────────────────────────────────────────────────────

class _RecordCard extends ConsumerWidget {
  const _RecordCard({required this.record});
  final RecordDto record;

  void _showRecordDetailsSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceMedium,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return _RecordDetailSheetContent(record: record);
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dateFormatter = DateFormat('dd/MM/yyyy');
    final isSealed = record.status == RecordStatus.sealed;
    final statusColor = isSealed ? AppColors.slackGreen : AppColors.infoBlue;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: GestureDetector(
        onTap: () => context.push('/records/${record.id}'),
        onLongPress: () => _showRecordDetailsSheet(context, ref),
        child: GlassCard(
        padding: const EdgeInsets.all(16),
        borderRadius: 16,
        borderColor: AppColors.border,
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: statusColor.withValues(alpha: 0.35),
                  width: 1.2,
                ),
              ),
              child: Icon(
                isSealed ? Icons.lock_outline_rounded : Icons.folder_open_rounded,
                color: statusColor,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    record.title,
                    style: const TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.2,
                    ),
                  ),
                  if (record.description != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      record.description!,
                      style: const TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        color: AppColors.textSecondary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: statusColor.withValues(alpha: 0.4),
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          record.statusLabel.toUpperCase(),
                          style: TextStyle(
                            fontFamily: 'Plus Jakarta Sans',
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: statusColor,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        dateFormatter.format(record.createdAt),
                        style: const TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          color: AppColors.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    );
  }
}

// ── Transfer Package Card ──────────────────────────────────────────────────

class _TransferPackageCard extends ConsumerWidget {
  const _TransferPackageCard({required this.pkg});
  final TransferPackageDto pkg;

  Color get _statusColor => switch (pkg.status) {
        TransferPackageStatus.draft => AppColors.textSecondary,
        TransferPackageStatus.submitted => AppColors.infoBlue,
        TransferPackageStatus.receivedChecking => AppColors.warningOrange,
        TransferPackageStatus.accepted => AppColors.slackGreen,
        TransferPackageStatus.rejected => AppColors.alertRed,
        TransferPackageStatus.archived => AppColors.textSecondary,
      };

  Widget _buildActionButton(BuildContext context, WidgetRef ref, {required String label, required Color color, required VoidCallback onPressed}) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        minimumSize: const Size(0, 36),
      ),
      onPressed: onPressed,
      child: Text(label, style: const TextStyle(fontSize: 12)),
    );
  }

  void _showRejectDialog(BuildContext context, WidgetRef ref, String id) {
    final reasonController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceMedium,
        title: const Text('Từ chối gói hồ sơ', style: TextStyle(fontFamily: 'Plus Jakarta Sans', color: AppColors.textPrimary)),
        content: TextField(
          controller: reasonController,
          decoration: const InputDecoration(labelText: 'Lý do'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.alertRed),
            onPressed: () async {
              if (reasonController.text.trim().isEmpty) return;
              try {
                await ref.read(recordsRepositoryProvider).rejectPackage(id, reasonController.text.trim());
                if (context.mounted) {
                  Navigator.pop(context);
                  ref.invalidate(transferPackageListProvider);
                  AppSnackbar.showSuccess(context, 'Đã từ chối gói hồ sơ');
                }
              } catch (e) {
                if (context.mounted) AppSnackbar.showError(context, e.toString());
              }
            },
            child: const Text('Từ chối'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dateFormatter = DateFormat('dd/MM/yyyy');
    final color = _statusColor;

    final actions = <Widget>[];

    if (pkg.status == TransferPackageStatus.draft) {
      actions.add(_buildActionButton(
        context,
        ref,
        label: 'Nộp',
        color: AppColors.accent,
        onPressed: () async {
          try {
            await ref.read(recordsRepositoryProvider).submitPackage(pkg.id);
            ref.invalidate(transferPackageListProvider);
            if (context.mounted) AppSnackbar.showSuccess(context, 'Đã nộp gói hồ sơ');
          } catch (e) {
            if (context.mounted) AppSnackbar.showError(context, e.toString());
          }
        },
      ));
    } else if (pkg.status == TransferPackageStatus.submitted) {
      actions.add(_buildActionButton(
        context,
        ref,
        label: 'Đánh dấu đã nhận',
        color: AppColors.warningOrange,
        onPressed: () async {
          try {
            await ref.read(recordsRepositoryProvider).receivePackage(pkg.id);
            ref.invalidate(transferPackageListProvider);
            if (context.mounted) AppSnackbar.showSuccess(context, 'Đã nhận gói hồ sơ');
          } catch (e) {
            if (context.mounted) AppSnackbar.showError(context, e.toString());
          }
        },
      ));
    } else if (pkg.status == TransferPackageStatus.receivedChecking) {
      actions.add(_buildActionButton(
        context,
        ref,
        label: 'Chấp nhận',
        color: AppColors.successGreen,
        onPressed: () async {
          try {
            await ref.read(recordsRepositoryProvider).acceptPackage(pkg.id);
            ref.invalidate(transferPackageListProvider);
            if (context.mounted) AppSnackbar.showSuccess(context, 'Đã chấp nhận gói hồ sơ');
          } catch (e) {
            if (context.mounted) AppSnackbar.showError(context, e.toString());
          }
        },
      ));
      actions.add(const SizedBox(width: 8));
      actions.add(_buildActionButton(
        context,
        ref,
        label: 'Từ chối',
        color: AppColors.alertRed,
        onPressed: () => _showRejectDialog(context, ref, pkg.id),
      ));
    } else if (pkg.status == TransferPackageStatus.accepted) {
      actions.add(_buildActionButton(
        context,
        ref,
        label: 'Lưu trữ',
        color: AppColors.textSecondary,
        onPressed: () async {
          try {
            await ref.read(recordsRepositoryProvider).archivePackage(pkg.id);
            ref.invalidate(transferPackageListProvider);
            if (context.mounted) AppSnackbar.showSuccess(context, 'Đã lưu trữ gói hồ sơ');
          } catch (e) {
            if (context.mounted) AppSnackbar.showError(context, e.toString());
          }
        },
      ));
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: GestureDetector(
        onTap: () => context.push('/transfer-packages/${pkg.id}'),
        child: GlassCard(
          padding: const EdgeInsets.all(16),
          borderRadius: 16,
          borderColor: AppColors.border,
          child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: color.withValues(alpha: 0.35),
                      width: 1.2,
                    ),
                  ),
                  child: Icon(
                    Icons.inventory_2_rounded,
                    color: color,
                    size: 24,
                  ),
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
                          fontSize: 16,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: color.withValues(alpha: 0.4),
                                width: 0.8,
                              ),
                            ),
                            child: Text(
                              pkg.status.displayLabel.toUpperCase(),
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: color,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            dateFormatter.format(pkg.createdAt),
                            style: const TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              color: AppColors.textSecondary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (actions.isNotEmpty) ...[
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: actions,
              ),
            ],
          ],
        ),
      ),
    ),
  );
  }
}

// ── Record Detail Sheet Content ────────────────────────────────────────────

class _RecordDetailSheetContent extends ConsumerWidget {
  const _RecordDetailSheetContent({required this.record});
  final RecordDto record;

  void _showAddEntryDialog(BuildContext context, WidgetRef ref) {
    final docIdController = TextEditingController();
    final versionIdController = TextEditingController();
    DocumentDto? selectedDocument;
    DocumentVersionDto? selectedVersion;
    List<DocumentVersionDto> versions = [];
    bool isLoadingVersions = false;
    String? errorLoadingVersions;
    bool showManualInput = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            backgroundColor: AppColors.surfaceMedium,
            title: const Text(
              'Thêm tài liệu vào hồ sơ',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontFamily: 'Plus Jakarta Sans',
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!showManualInput) ...[
                    const Text(
                      'Tài liệu',
                      style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.surfaceLight,
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: const BorderSide(color: AppColors.border, width: 0.5),
                        ),
                      ),
                      onPressed: () async {
                        final doc = await showModalBottomSheet<DocumentDto>(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (c) => const SelectDocumentSheet(title: 'Chọn tài liệu'),
                        );
                        if (doc != null) {
                          setState(() {
                            selectedDocument = doc;
                            docIdController.text = doc.id;
                            selectedVersion = null;
                            versionIdController.text = '';
                            versions = [];
                            isLoadingVersions = true;
                            errorLoadingVersions = null;
                          });
                          try {
                            final loadedVersions = await ref
                                .read(documentsRepositoryProvider)
                                .listVersions(doc.id);
                            setState(() {
                              versions = loadedVersions;
                              isLoadingVersions = false;
                              errorLoadingVersions = null;
                              if (loadedVersions.isNotEmpty) {
                                selectedVersion = loadedVersions.first;
                                versionIdController.text = selectedVersion!.id;
                              }
                            });
                          } catch (e) {
                            setState(() {
                              isLoadingVersions = false;
                              errorLoadingVersions = e.toString();
                            });
                            if (context.mounted) {
                              AppSnackbar.showError(context, 'Không thể tải danh sách phiên bản');
                            }
                          }
                        }
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              selectedDocument?.title ?? 'Nhấn để chọn tài liệu...',
                              style: TextStyle(
                                color: selectedDocument != null
                                    ? AppColors.textPrimary
                                    : AppColors.textMuted,
                                fontSize: 14,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const Icon(Icons.arrow_drop_down, color: AppColors.textMuted),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (selectedDocument != null) ...[
                      const Text(
                        'Phiên bản tài liệu',
                        style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                      ),
                      const SizedBox(height: 6),
                      if (isLoadingVersions)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 8),
                          child: Center(child: AppLoadingIndicator()),
                        )
                      else if (errorLoadingVersions != null)
                        Text(
                          'Lỗi: $errorLoadingVersions',
                          style: const TextStyle(color: AppColors.alertRed, fontSize: 13),
                        )
                      else if (versions.isEmpty)
                        const Text(
                          'Không có phiên bản nào cho tài liệu này',
                          style: TextStyle(color: AppColors.alertRed, fontSize: 13),
                        )
                      else
                        DropdownButtonFormField<DocumentVersionDto>(
                          dropdownColor: AppColors.surfaceMedium,
                          initialValue: selectedVersion,
                          decoration: InputDecoration(
                            fillColor: AppColors.surfaceLight,
                            filled: true,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          items: versions.map((v) {
                            return DropdownMenuItem<DocumentVersionDto>(
                              value: v,
                              child: Text(
                                'v${v.version} (${v.fileSizeDisplay})',
                                style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
                              ),
                            );
                          }).toList(),
                          onChanged: (v) {
                            if (v != null) {
                              setState(() {
                                selectedVersion = v;
                                versionIdController.text = v.id;
                              });
                            }
                          },
                        ),
                    ],
                    const SizedBox(height: 12),
                    Center(
                      child: TextButton.icon(
                        onPressed: () => setState(() => showManualInput = true),
                        icon: const Icon(Icons.edit_note_rounded, size: 18, color: AppColors.textSecondary),
                        label: const Text(
                          'Tự nhập ID thủ công',
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
                        ),
                      ),
                    ),
                  ] else ...[
                    TextField(
                      controller: docIdController,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: const InputDecoration(
                        labelText: 'ID tài liệu (UUID)',
                        hintText: 'Nhập UUID tài liệu',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: versionIdController,
                      style: const TextStyle(color: AppColors.textPrimary),
                      decoration: const InputDecoration(
                        labelText: 'ID phiên bản tài liệu (UUID)',
                        hintText: 'Nhập UUID phiên bản',
                      ),
                    ),
                    const SizedBox(height: 12),
                    Center(
                      child: TextButton.icon(
                        onPressed: () => setState(() {
                          showManualInput = false;
                          selectedDocument = null;
                          selectedVersion = null;
                          docIdController.clear();
                          versionIdController.clear();
                        }),
                        icon: const Icon(Icons.list_alt_rounded, size: 18, color: AppColors.textSecondary),
                        label: const Text(
                          'Chọn từ danh sách tài liệu',
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Hủy'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final docId = docIdController.text.trim();
                  final verId = versionIdController.text.trim();
                  if (docId.isEmpty || verId.isEmpty) return;
                  try {
                    await ref.read(recordsRepositoryProvider).addDocumentToRecord(
                          recordId: record.id,
                          documentId: docId,
                          documentVersionId: verId,
                        );
                    if (ctx.mounted) Navigator.pop(ctx);
                    ref.invalidate(recordDetailProvider(record.id));
                    ref.invalidate(recordListProvider);
                    if (context.mounted) {
                      AppSnackbar.showSuccess(context, 'Đã thêm tài liệu vào hồ sơ');
                    }
                  } catch (e) {
                    if (ctx.mounted) {
                      AppSnackbar.showError(ctx, e.toString());
                    }
                  }
                },
                child: const Text('Thêm'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recordAsync = ref.watch(recordDetailProvider(record.id));
    final dateFormatter = DateFormat('dd/MM/yyyy HH:mm');

    return recordAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(40),
        child: Center(child: AppLoadingIndicator()),
      ),
      error: (e, _) => Padding(
        padding: const EdgeInsets.all(20),
        child: AppErrorWidget(
          error: e is AppError ? e : UnknownError(message: e.toString()),
          onRetry: () => ref.invalidate(recordDetailProvider(record.id)),
        ),
      ),
      data: (rec) {
        final isSealed = rec.status == RecordStatus.sealed;
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        rec.title,
                        style: const TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isSealed
                            ? AppColors.slackGreen.withValues(alpha: 0.12)
                            : AppColors.infoBlue.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        rec.statusLabel,
                        style: TextStyle(
                          color: isSealed
                              ? AppColors.slackGreen
                              : AppColors.infoBlue,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (rec.description != null) ...[
                  Text(
                    rec.description!,
                    style: const TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      color: AppColors.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Text(
                  'Đã tạo: ${dateFormatter.format(rec.createdAt)}',
                  style: const TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Danh sách tài liệu (${rec.entries.length})',
                      style: const TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (!isSealed)
                      TextButton.icon(
                        onPressed: () => _showAddEntryDialog(context, ref),
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Thêm TL'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.accent,
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (rec.entries.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Center(
                      child: Text(
                        'Chưa có tài liệu nào được thêm vào hồ sơ này.',
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          color: AppColors.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: rec.entries.length,
                    itemBuilder: (ctx, i) {
                      final entry = rec.entries[i];
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceLight,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: AppColors.border, width: 0.5),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tài liệu: ${entry.documentId}',
                              style: const TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                                color: AppColors.textPrimary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Phiên bản: ${entry.documentVersionId}',
                              style: const TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                const SizedBox(height: 20),
                if (!isSealed) ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.slackGreen),
                      onPressed: () async {
                        try {
                          await ref
                              .read(recordsRepositoryProvider)
                              .sealRecord(rec.id);
                          if (context.mounted) {
                            Navigator.pop(context);
                            ref.invalidate(recordListProvider);
                            AppSnackbar.showSuccess(
                                context, 'Đã khóa hồ sơ');
                          }
                        } catch (e) {
                          if (context.mounted) {
                            AppSnackbar.showError(context, e.toString());
                          }
                        }
                      },
                      child: const Text('Khóa hồ sơ'),
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.infoBlue),
                      onPressed: () async {
                        try {
                          await ref
                              .read(recordsRepositoryProvider)
                              .createTransferPackage(rec.id);
                          if (context.mounted) {
                            Navigator.pop(context);
                            ref.invalidate(transferPackageListProvider);
                            AppSnackbar.showSuccess(
                                context, 'Đã tạo gói chuyển giao');
                          }
                        } catch (e) {
                          if (context.mounted) {
                            AppSnackbar.showError(context, e.toString());
                          }
                        }
                      },
                      child: const Text('Tạo gói chuyển giao'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class SelectDocumentSheet extends ConsumerStatefulWidget {
  const SelectDocumentSheet({super.key, required this.title});
  final String title;

  @override
  ConsumerState<SelectDocumentSheet> createState() => _SelectDocumentSheetState();
}

class _SelectDocumentSheetState extends ConsumerState<SelectDocumentSheet> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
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
              const Icon(Icons.description_outlined,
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
          TextField(
            controller: _searchController,
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 15),
            decoration: InputDecoration(
              hintText: 'Tìm kiếm tài liệu theo tiêu đề...',
              hintStyle:
                  const TextStyle(color: AppColors.textMuted, fontSize: 14),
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
          Flexible(
            child: Consumer(
              builder: (context, ref, _) {
                final docsAsync = ref.watch(documentListProvider(null));
                return docsAsync.when(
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
                          'Không thể tải danh sách tài liệu (${err.toString()})',
                          style: const TextStyle(
                              color: AppColors.alertRed, fontSize: 13),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: () => ref.invalidate(documentListProvider(null)),
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: const Text('Thử lại'),
                        ),
                      ],
                    ),
                  ),
                  data: (docs) {
                    final filtered = docs.where((d) {
                      if (_searchQuery.isEmpty) return true;
                      return d.title.toLowerCase().contains(_searchQuery) ||
                          d.id.toLowerCase().contains(_searchQuery);
                    }).toList();

                    if (filtered.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Text(
                            docs.isEmpty
                                ? 'Không có tài liệu nào trong kho.'
                                : 'Không tìm thấy tài liệu nào khớp với "$_searchQuery".',
                            style: const TextStyle(
                                color: AppColors.textMuted, fontSize: 14),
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
                        final doc = filtered[index];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.description_outlined,
                              color: AppColors.primary,
                              size: 18,
                            ),
                          ),
                          title: Text(
                            doc.title,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                          subtitle: Text(
                            'Loại: ${doc.documentType} • Phiên bản hiện tại: v${doc.currentVersion}',
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 13,
                            ),
                          ),
                          onTap: () => Navigator.pop(context, doc),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class SelectRecordSheet extends ConsumerStatefulWidget {
  const SelectRecordSheet({super.key, required this.title});
  final String title;

  @override
  ConsumerState<SelectRecordSheet> createState() => _SelectRecordSheetState();
}

class _SelectRecordSheetState extends ConsumerState<SelectRecordSheet> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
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
              const Icon(Icons.folder_open_rounded, color: AppColors.accent, size: 22),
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
                icon: const Icon(Icons.close_rounded, color: AppColors.textMuted, size: 20),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _searchController,
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 15),
            decoration: InputDecoration(
              hintText: 'Tìm kiếm hồ sơ...',
              hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
              prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textMuted, size: 20),
              filled: true,
              fillColor: AppColors.surfaceLight,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
            ),
            onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
          ),
          const SizedBox(height: 12),
          Flexible(
            child: Consumer(
              builder: (context, ref, _) {
                final recordsAsync = ref.watch(recordListProvider);
                return recordsAsync.when(
                  loading: () => const Center(child: AppLoadingIndicator()),
                  error: (err, _) => Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Text('Lỗi: $err', style: const TextStyle(color: AppColors.alertRed)),
                  ),
                  data: (records) {
                    final filtered = records.where((r) {
                      if (_searchQuery.isEmpty) return true;
                      return r.title.toLowerCase().contains(_searchQuery) ||
                          (r.description?.toLowerCase().contains(_searchQuery) ?? false);
                    }).toList();

                    if (filtered.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Text('Không tìm thấy hồ sơ nào.', style: TextStyle(color: AppColors.textMuted)),
                        ),
                      );
                    }

                    return ListView.separated(
                      shrinkWrap: true,
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const Divider(color: AppColors.divider, height: 1),
                      itemBuilder: (ctx, i) {
                        final rec = filtered[i];
                        return ListTile(
                          title: Text(rec.title, style: const TextStyle(color: AppColors.textPrimary)),
                          subtitle: Text(rec.description ?? 'Không có mô tả', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                          onTap: () => Navigator.pop(context, rec),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
