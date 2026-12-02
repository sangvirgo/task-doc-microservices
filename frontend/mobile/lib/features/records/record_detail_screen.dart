// lib/features/records/record_detail_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
import 'records_repository.dart';

final recordDetailScreenProvider =
    FutureProvider.autoDispose.family<RecordDto, String>((ref, id) async {
  return ref.read(recordsRepositoryProvider).getRecord(id);
});

class RecordDetailScreen extends ConsumerStatefulWidget {
  const RecordDetailScreen({super.key, required this.recordId});

  final String recordId;

  @override
  ConsumerState<RecordDetailScreen> createState() => _RecordDetailScreenState();
}

class _RecordDetailScreenState extends ConsumerState<RecordDetailScreen> {
  bool _isSealing = false;
  bool _isCreatingPackage = false;

  void _showAddEntryDialog(BuildContext context, RecordDto record) {
    DocumentDto? selectedDocument;
    DocumentVersionDto? selectedVersion;
    List<DocumentVersionDto> versions = [];
    bool isLoadingVersions = false;
    String? errorLoadingVersions;
    bool showManualInput = false;
    final docIdController = TextEditingController();
    final versionIdController = TextEditingController();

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
              'Thêm tài liệu vào hồ sơ',
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                fontSize: 16.5,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Chọn từ danh sách:',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      TextButton(
                        onPressed: () => setModalState(() => showManualInput = !showManualInput),
                        child: Text(
                          showManualInput ? 'Chọn danh sách' : 'Nhập UUID thủ công',
                          style: const TextStyle(fontSize: 11.5, color: AppColors.accent),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (!showManualInput) ...[
                    docsAsync.when(
                      loading: () => const Center(
                        child: Padding(
                          padding: EdgeInsets.all(12),
                          child: CircularProgressIndicator(color: AppColors.accent, strokeWidth: 2),
                        ),
                      ),
                      error: (err, _) => Text(
                        'Không thể tải tài liệu: $err',
                        style: const TextStyle(color: AppColors.alertRed, fontSize: 11.5),
                      ),
                      data: (docs) {
                        if (docs.isEmpty) {
                          return const Text(
                            'Chưa có tài liệu nào trong không gian.',
                            style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                          );
                        }
                        return DropdownButtonFormField<DocumentDto>(
                          dropdownColor: AppColors.surfaceMedium,
                          isExpanded: true,
                          initialValue: selectedDocument,
                          decoration: const InputDecoration(
                            labelText: 'Tài liệu *',
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          ),
                          items: docs.map((d) {
                            return DropdownMenuItem(
                              value: d,
                              child: Text(
                                d.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 13),
                              ),
                            );
                          }).toList(),
                          onChanged: (doc) async {
                            if (doc == null) return;
                            setModalState(() {
                              selectedDocument = doc;
                              selectedVersion = null;
                              isLoadingVersions = true;
                              errorLoadingVersions = null;
                            });
                            try {
                              final vRes = await ref
                                  .read(documentsRepositoryProvider)
                                  .listVersions(doc.id);
                              setModalState(() {
                                versions = vRes;
                                if (versions.isNotEmpty) {
                                  selectedVersion = versions.first;
                                }
                                isLoadingVersions = false;
                              });
                            } catch (e) {
                              setModalState(() {
                                isLoadingVersions = false;
                                errorLoadingVersions = e.toString();
                              });
                            }
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    if (isLoadingVersions)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(8),
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(color: AppColors.accent, strokeWidth: 2),
                          ),
                        ),
                      )
                    else if (errorLoadingVersions != null)
                      Text(
                        'Lỗi tải phiên bản: $errorLoadingVersions',
                        style: const TextStyle(color: AppColors.alertRed, fontSize: 11),
                      )
                    else if (selectedDocument != null && versions.isNotEmpty)
                      DropdownButtonFormField<DocumentVersionDto>(
                        dropdownColor: AppColors.surfaceMedium,
                        isExpanded: true,
                        initialValue: selectedVersion,
                        decoration: const InputDecoration(
                          labelText: 'Phiên bản *',
                          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        ),
                        items: versions.map((v) {
                          return DropdownMenuItem(
                            value: v,
                            child: Text(
                              'v${v.version} (${(v.fileSize / 1024).toStringAsFixed(1)} KB)',
                              style: const TextStyle(fontSize: 13),
                            ),
                          );
                        }).toList(),
                        onChanged: (v) {
                          setModalState(() => selectedVersion = v);
                        },
                      ),
                  ] else ...[
                    TextField(
                      controller: docIdController,
                      decoration: const InputDecoration(
                        labelText: 'Mã tài liệu (UUID) *',
                        hintText: 'Nhập UUID tài liệu...',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: versionIdController,
                      decoration: const InputDecoration(
                        labelText: 'Mã phiên bản (UUID) *',
                        hintText: 'Nhập UUID phiên bản...',
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Hủy', style: TextStyle(color: AppColors.textSecondary)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
                onPressed: () async {
                  final String docId;
                  final String verId;

                  if (showManualInput) {
                    docId = docIdController.text.trim();
                    verId = versionIdController.text.trim();
                  } else {
                    if (selectedDocument == null || selectedVersion == null) {
                      AppSnackbar.showError(context, 'Vui lòng chọn tài liệu và phiên bản');
                      return;
                    }
                    docId = selectedDocument!.id;
                    verId = selectedVersion!.id;
                  }

                  if (docId.isEmpty || verId.isEmpty) {
                    AppSnackbar.showError(context, 'Thông tin tài liệu không hợp lệ');
                    return;
                  }

                  try {
                    await ref.read(recordsRepositoryProvider).addDocumentToRecord(
                          recordId: record.id,
                          documentId: docId,
                          documentVersionId: verId,
                        );
                    if (context.mounted) {
                      Navigator.pop(ctx);
                      ref.invalidate(recordDetailScreenProvider(widget.recordId));
                      AppSnackbar.showSuccess(context, 'Đã thêm tài liệu vào hồ sơ');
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
                },
                child: const Text('Thêm vào', style: TextStyle(color: Colors.white)),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _handleSealRecord(RecordDto record) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceMedium,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text(
          'Niêm phong hồ sơ',
          style: TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        content: const Text(
          'Sau khi niêm phong, bạn sẽ KHÔNG THỂ thêm hoặc xóa bớt tài liệu khỏi hồ sơ này nữa. Bạn có chắc chắn muốn niêm phong?',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy', style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.slackGreen),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xác nhận Niêm phong', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() => _isSealing = true);
      try {
        await ref.read(recordsRepositoryProvider).sealRecord(record.id);
        ref.invalidate(recordDetailScreenProvider(widget.recordId));
        if (mounted) {
          AppSnackbar.showSuccess(context, 'Hồ sơ đã được niêm phong an toàn.');
        }
      } on AppError catch (e) {
        if (mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
      } catch (e) {
        if (mounted) AppSnackbar.showError(context, e.toString());
      } finally {
        if (mounted) setState(() => _isSealing = false);
      }
    }
  }

  Future<void> _handleCreateTransferPackage(RecordDto record) async {
    setState(() => _isCreatingPackage = true);
    try {
      final pkg = await ref.read(recordsRepositoryProvider).createTransferPackage(record.id);
      if (mounted) {
        AppSnackbar.showSuccess(context, 'Đã tạo gói chuyển giao thành công');
        context.push('/transfer-packages/${pkg.id}');
      }
    } on AppError catch (e) {
      if (mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
    } catch (e) {
      if (mounted) AppSnackbar.showError(context, e.toString());
    } finally {
      if (mounted) setState(() => _isCreatingPackage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final recordAsync = ref.watch(recordDetailScreenProvider(widget.recordId));
    final currentUser = ref.watch(currentUserProvider);
    final canSubmitArchive = currentUser?.capabilities.contains('ARCHIVE_SUBMIT') ?? false;

    return Scaffold(
      backgroundColor: AppColors.surfaceDarkest,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceDark,
        title: const Text(
          'Chi tiết hồ sơ lưu trữ',
          style: TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontWeight: FontWeight.w800,
            fontSize: 17,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(recordDetailScreenProvider(widget.recordId)),
            tooltip: 'Làm mới',
          ),
        ],
      ),
      body: DotGridBackground(
        child: recordAsync.when(
          loading: () => const ShimmerCardList(count: 4),
          error: (err, _) => AppErrorWidget(
            error: err is AppError ? err : UnknownError(message: err.toString()),
            onRetry: () => ref.invalidate(recordDetailScreenProvider(widget.recordId)),
          ),
          data: (record) {
            final isSealed = record.status == RecordStatus.sealed;
            final statusColor = isSealed ? AppColors.slackGreen : AppColors.infoBlue;
            final dateFormatter = DateFormat('dd/MM/yyyy HH:mm');

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              children: [
                // ── Header Card ───────────────────────────────────────
                GlassCard(
                  padding: const EdgeInsets.all(18),
                  borderRadius: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: statusColor.withValues(alpha: 0.35)),
                            ),
                            child: Icon(
                              isSealed ? Icons.lock_rounded : Icons.folder_open_rounded,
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
                                    fontSize: 17,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: statusColor.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    isSealed ? 'ĐÃ NIÊM PHONG (SEALED)' : 'ĐANG MỞ (OPEN)',
                                    style: TextStyle(
                                      fontFamily: 'Plus Jakarta Sans',
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: statusColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (record.description != null && record.description!.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Text(
                          record.description!,
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      const Divider(color: AppColors.divider, height: 1),
                      const SizedBox(height: 10),
                      _detailRow('Mã hồ sơ', record.id),
                      _detailRow('Người tạo', record.creatorId),
                      _detailRow('Ngày tạo', dateFormatter.format(record.createdAt.toLocal())),
                      _detailRow('Cập nhật', dateFormatter.format(record.updatedAt.toLocal())),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // ── Entries Header ────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'TÀI LIỆU ĐÍNH KÈM (${record.entries.length})',
                      style: const TextStyle(
                        fontFamily: 'Plus Jakarta Sans',
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    if (!isSealed)
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.accent,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: () => _showAddEntryDialog(context, record),
                        icon: const Icon(Icons.add_rounded, size: 16),
                        label: const Text(
                          'Thêm tài liệu',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),

                // ── Entries List ──────────────────────────────────────
                if (record.entries.isEmpty)
                  const EmptyStateWidget(
                    icon: Icons.description_outlined,
                    title: 'Chưa có tài liệu nào',
                    subtitle: 'Thêm tài liệu vào hồ sơ trước khi thực hiện niêm phong chuyển giao.',
                  )
                else
                  ...record.entries.map(
                    (entry) => Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceMedium,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.glassBorder),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.slackCyan.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.article_rounded, color: AppColors.slackCyan, size: 20),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Tài liệu ID: ${entry.documentId}',
                                  style: const TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: AppColors.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Version ID: ${entry.documentVersionId}',
                                  style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Đã thêm: ${dateFormatter.format(entry.addedAt.toLocal())}',
                                  style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.textMuted),
                            onPressed: () => context.push('/documents/${entry.documentId}'),
                            tooltip: 'Xem tài liệu',
                          ),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 24),

                // ── Actions ───────────────────────────────────────────
                if (!isSealed) ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.slackGreen,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _isSealing ? null : () => _handleSealRecord(record),
                      icon: _isSealing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.lock_outline_rounded, color: Colors.white),
                      label: const Text(
                        'Niêm phong hồ sơ (Seal Record)',
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ] else if (canSubmitArchive) ...[
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.accent,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onPressed: _isCreatingPackage ? null : () => _handleCreateTransferPackage(record),
                      icon: _isCreatingPackage
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.inventory_2_rounded, color: Colors.white),
                      label: const Text(
                        'Tạo gói chuyển giao lưu trữ',
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                          color: Colors.white,
                        ),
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
