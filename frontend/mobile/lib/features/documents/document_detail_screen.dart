// lib/features/documents/document_detail_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/errors/app_error.dart';
import '../../core/models/document_model.dart';
import '../../core/models/record_model.dart';
import '../../core/models/task_model.dart';
import '../../shared/app_theme.dart';
import '../../shared/widgets/app_snackbar.dart';
import '../../shared/widgets/error_widget.dart';
import '../../shared/widgets/loading_widget.dart';
import '../../shared/widgets/security_level_badge.dart';
import '../tasks/tasks_repository.dart';
import '../records/retention_disposal_repository.dart';
import 'document_preview_screen.dart';
import 'documents_repository.dart';

// ── Providers ──────────────────────────────────────────────────────────────

final documentDetailProvider =
    FutureProvider.family<DocumentDto, String>(
        (ref, id) => ref.read(documentsRepositoryProvider).getDocument(id));

final documentVersionsProvider =
    FutureProvider.family<List<DocumentVersionDto>, String>((ref, id) =>
        ref.read(documentsRepositoryProvider).listVersions(id));

final documentHoldsProvider =
    FutureProvider.family<List<RetentionHoldDto>, String>((ref, id) async {
  return ref.read(retentionDisposalRepositoryProvider).listHolds(documentId: id);
});

final userTasksListProvider = FutureProvider<List<TaskDto>>((ref) async {
  final repo = ref.read(tasksRepositoryProvider);
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  // fetch both created and assigned tasks
  final assigned = await repo.listTasks(assigneeId: user.id);
  final created = await repo.listTasks(creatorId: user.id);
  final all = [...assigned, ...created];
  // de-duplicate by id
  final ids = <String>{};
  final unique = <TaskDto>[];
  for (final t in all) {
    if (ids.add(t.id)) {
      unique.add(t);
    }
  }
  return unique;
});

// ── Screen ─────────────────────────────────────────────────────────────────

class DocumentDetailScreen extends ConsumerStatefulWidget {
  const DocumentDetailScreen({
    super.key,
    required this.documentId,
    this.taskId,
  });
  final String documentId;
  final String? taskId;

  @override
  ConsumerState<DocumentDetailScreen> createState() =>
      _DocumentDetailScreenState();
}

class _DocumentDetailScreenState extends ConsumerState<DocumentDetailScreen> {
  late final TextEditingController _taskIdController;
  bool _isDownloading = false;
  String? _selectedTaskTitle;
  bool _showManualInput = false;
  double _downloadProgress = 0;
  String? _downloadedPath;

  @override
  void initState() {
    super.initState();
    _taskIdController = TextEditingController(text: widget.taskId ?? '');
  }

  @override
  void dispose() {
    _taskIdController.dispose();
    super.dispose();
  }

  Future<void> _download(DocumentDto doc, int version,
      {required String taskId, String? mimeType}) async {
    if (taskId.trim().isEmpty) {
      if (mounted) {
        AppSnackbar.showError(
          context,
          'Yêu cầu ID nhiệm vụ để yêu cầu vé tải xuống',
        );
      }
      return;
    }

    setState(() {
      _isDownloading = true;
      _downloadProgress = 0;
    });

    try {
      final repo = ref.read(documentsRepositoryProvider);

      // Step 1: Request ticket
      final ticket = await repo.requestDownloadTicket(
        doc.id,
        taskId: taskId,
        version: version,
        expiresInSeconds: 3600,
      );

      if (ticket.isExpired) {
        throw const DownloadError(
            message: 'Vé tải xuống đã hết hạn trước khi sử dụng');
      }

      // Step 2: Determine save path with correct extension
      final dir = await getApplicationDocumentsDirectory();
      final ext = mimeType != null ? _extFromMime(mimeType) : '';
      final safeName = doc.title.replaceAll(RegExp(r'[^\w\s-]'), '_');
      final savePath = '${dir.path}/${safeName}_v$version$ext';

      // Step 3: Redeem — single use, never retry blindly
      await repo.redeemDownloadTicket(
        documentId: doc.id,
        version: version,
        ticketId: ticket.id,
        savePath: savePath,
        onProgress: (received, total) {
          if (total > 0) {
            setState(() =>
                _downloadProgress = received / total);
          }
        },
      );

      setState(() => _downloadedPath = savePath);
      if (mounted) {
        AppSnackbar.showSuccess(context, 'Đã tải xuống bộ nhớ ứng dụng');
      }
    } on AppError catch (e) {
      if (mounted) {
        AppSnackbar.showError(context, errorDisplayMessage(e));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isDownloading = false;
          _downloadProgress = 0;
        });
      }
    }
  }

  /// Maps common MIME types to file extensions.
  String _extFromMime(String mime) {
    return switch (mime.toLowerCase()) {
      'application/pdf' => '.pdf',
      'application/msword' => '.doc',
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document' =>
        '.docx',
      'application/vnd.ms-excel' => '.xls',
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' =>
        '.xlsx',
      'application/vnd.ms-powerpoint' => '.ppt',
      'application/vnd.openxmlformats-officedocument.presentationml.presentation' =>
        '.pptx',
      'image/jpeg' => '.jpg',
      'image/png' => '.png',
      'image/gif' => '.gif',
      'image/webp' => '.webp',
      'text/plain' => '.txt',
      'text/csv' => '.csv',
      'application/zip' => '.zip',
      _ => '',
    };
  }

  @override
  Widget build(BuildContext context) {
    final docAsync = ref.watch(documentDetailProvider(widget.documentId));
    final versionsAsync =
        ref.watch(documentVersionsProvider(widget.documentId));
    final dateFormatter = DateFormat('dd/MM/yyyy HH:mm');

    return Scaffold(
      backgroundColor: AppColors.surfaceDarkest,
      body: docAsync.when(
        loading: () => const AppLoadingScreen(message: 'Đang tải tài liệu…'),
        error: (err, _) => Scaffold(
          appBar: AppBar(title: const Text('Tài liệu')),
          body: AppErrorWidget(
            error: err is AppError
                ? err
                : UnknownError(message: err.toString()),
            onRetry: () =>
                ref.invalidate(documentDetailProvider(widget.documentId)),
          ),
        ),
        data: (doc) => NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverAppBar(
              pinned: true,
              backgroundColor: AppColors.surfaceDark,
              foregroundColor: AppColors.textPrimary,
              expandedHeight: 160,
              flexibleSpace: FlexibleSpaceBar(
                titlePadding: const EdgeInsets.only(left: 56, bottom: 16),
                title: Text(
                  doc.title,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xFF0D3A5C),
                        AppColors.surfaceDark
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
          body: RefreshIndicator(
            color: AppColors.accent,
            backgroundColor: AppColors.surfaceMedium,
            onRefresh: () async {
              ref.invalidate(documentDetailProvider(widget.documentId));
              ref.invalidate(documentVersionsProvider(widget.documentId));
            },
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Security badge + status
                  Row(
                    children: [
                      SecurityLevelBadge(level: doc.securityLevel),
                      const SizedBox(width: 8),
                      _StatusBadge(label: doc.status.displayLabel),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Metadata card
                  _MetaCard(children: [
                    _MetaRow(
                      icon: Icons.category_outlined,
                      label: 'Loại',
                      value: doc.documentType,
                    ),
                    _MetaRow(
                      icon: Icons.layers_outlined,
                      label: 'Phiên bản',
                      value: 'v${doc.currentVersion}',
                    ),
                    _MetaRow(
                      icon: Icons.calendar_today_outlined,
                      label: 'Thời gian tạo',
                      value: dateFormatter.format(doc.createdAt),
                    ),
                    _MetaRow(
                      icon: Icons.update_rounded,
                      label: 'Cập nhật',
                      value: dateFormatter.format(doc.updatedAt),
                    ),
                    if (doc.retentionPolicy != null)
                      _MetaRow(
                        icon: Icons.archive_outlined,
                        label: 'Thời hạn lưu trữ',
                        value: doc.retentionPolicy!,
                      ),
                  ]),

                  const SizedBox(height: 24),

                  // Download section
                  const _SectionLabel('Tải xuống'),
                  const SizedBox(height: 10),
                  if (widget.taskId == null) ...[
                    if (!_showManualInput) ...[
                      if (_taskIdController.text.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceMedium,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.border, width: 0.5),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.task_alt_rounded, color: AppColors.accent),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Nhiệm vụ đã chọn:',
                                      style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                                    ),
                                    Text(
                                      _selectedTaskTitle ?? _taskIdController.text,
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close_rounded, color: AppColors.alertRed),
                                onPressed: () {
                                  setState(() {
                                    _taskIdController.clear();
                                    _selectedTaskTitle = null;
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ] else ...[
                        OutlinedButton.icon(
                          onPressed: () async {
                            final selectedTask = await showModalBottomSheet<TaskDto>(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (ctx) => const SelectTaskSheet(title: 'Chọn nhiệm vụ liên kết'),
                            );
                            if (selectedTask != null) {
                              setState(() {
                                _taskIdController.text = selectedTask.id;
                                _selectedTaskTitle = selectedTask.title;
                              });
                            }
                          },
                          icon: const Icon(Icons.task_alt_rounded, size: 18),
                          label: const Text('Chọn nhiệm vụ liên kết'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.accent,
                            side: const BorderSide(color: AppColors.accent, width: 1),
                            minimumSize: const Size(double.infinity, 44),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      Center(
                        child: TextButton.icon(
                          onPressed: () => setState(() => _showManualInput = true),
                          icon: const Icon(Icons.edit_note_rounded, size: 18, color: AppColors.textSecondary),
                          label: const Text(
                            'Tự nhập ID nhiệm vụ',
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
                          ),
                        ),
                      ),
                    ] else ...[
                      TextField(
                        controller: _taskIdController,
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: const InputDecoration(
                          labelText: 'ID nhiệm vụ để tải xuống bảo mật *',
                          hintText: 'Nhập UUID nhiệm vụ được liên kết với tài liệu này',
                          prefixIcon: Icon(
                            Icons.task_alt_rounded,
                            color: AppColors.textMuted,
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: TextButton.icon(
                          onPressed: () => setState(() {
                            _showManualInput = false;
                            _taskIdController.clear();
                            _selectedTaskTitle = null;
                          }),
                          icon: const Icon(Icons.list_alt_rounded, size: 18, color: AppColors.textSecondary),
                          label: const Text(
                            'Chọn từ danh sách nhiệm vụ',
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                  ],

                  if (_isDownloading)
                    _DownloadProgress(progress: _downloadProgress)
                  else
                    Row(
                      children: [
                        Expanded(
                          child: _PreviewButton(
                            onPreview: () {
                              final taskId = _taskIdController.text.trim();
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (ctx) => DocumentPreviewScreen(
                                    documentId: doc.id,
                                    version: doc.currentVersion,
                                    taskId: taskId.isEmpty ? null : taskId,
                                    title: doc.title,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _DownloadButton(
                            version: doc.currentVersion,
                            onDownload: () {
                              final taskId = _taskIdController.text.trim();
                              if (taskId.isEmpty) {
                                AppSnackbar.showError(
                                  context,
                                  'Yêu cầu ID nhiệm vụ để yêu cầu vé tải xuống',
                                );
                                return;
                              }
                              _download(
                                doc,
                                doc.currentVersion,
                                taskId: taskId,
                              );
                            },
                          ),
                        ),
                      ],
                    ),

                  if (_downloadedPath != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.successGreen.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.check_circle_rounded,
                              color: AppColors.successGreen, size: 16),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Đã lưu vào bộ nhớ ứng dụng',
                              style: TextStyle(
                                color: AppColors.successGreen,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Retention & Disposal
                  const _SectionLabel('Chính sách & Tiêu hủy'),
                  const SizedBox(height: 10),
                  _RetentionDisposalWidget(document: doc),

                  const SizedBox(height: 24),

                  // Versions list
                  const _SectionLabel('Các phiên bản'),
                  const SizedBox(height: 10),
                  versionsAsync.when(
                    loading: () => const AppLoadingIndicator(),
                    error: (err, _) => const InlineErrorBanner(
                      message: 'Không thể tải danh sách phiên bản',
                    ),
                    data: (versions) => Column(
                      children: versions
                          .map((v) => _VersionRow(
                                version: v,
                                onPreview: () {
                                  final taskId = _taskIdController.text.trim();
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (ctx) => DocumentPreviewScreen(
                                        documentId: doc.id,
                                        version: v.version,
                                        taskId: taskId.isEmpty ? null : taskId,
                                        title: doc.title,
                                      ),
                                    ),
                                  );
                                },
                                onDownload: () => _download(
                                  doc,
                                  v.version,
                                  taskId: _taskIdController.text.trim(),
                                  mimeType: v.mimeType,
                                ),
                                dateFormatter: dateFormatter,
                              ))
                          .toList(),
                    ),
                  ),

                  const SizedBox(height: 60),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DownloadProgress extends StatelessWidget {
  const _DownloadProgress({required this.progress});
  final double progress;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress > 0 ? progress : null,
            backgroundColor: AppColors.surfaceLight,
            valueColor:
                const AlwaysStoppedAnimation(AppColors.accent),
            minHeight: 6,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          progress > 0
              ? 'Đang tải xuống… ${(progress * 100).toStringAsFixed(0)}%'
              : 'Đang yêu cầu vé tải xuống…',
          style: const TextStyle(
              color: AppColors.textSecondary, fontSize: 13),
        ),
      ],
    );
  }
}

class _PreviewButton extends StatelessWidget {
  const _PreviewButton({required this.onPreview});
  final VoidCallback onPreview;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onPreview,
      icon: const Icon(Icons.visibility_rounded, size: 18),
      label: const Text('Xem trước bảo mật'),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        minimumSize: const Size(double.infinity, 46),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

class _DownloadButton extends StatelessWidget {
  const _DownloadButton(
      {required this.version, required this.onDownload});
  final int version;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onDownload,
      icon: const Icon(Icons.download_rounded, size: 18),
      label: Text('Tải xuống v$version'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.accent,
        side: const BorderSide(color: AppColors.accent, width: 1),
        minimumSize: const Size(double.infinity, 46),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

class _VersionRow extends StatelessWidget {
  const _VersionRow({
    required this.version,
    required this.onDownload,
    required this.onPreview,
    required this.dateFormatter,
  });
  final DocumentVersionDto version;
  final VoidCallback onDownload;
  final VoidCallback onPreview;
  final DateFormat dateFormatter;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceMedium,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Row(
        children: [
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.infoBlue.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              'v${version.version}',
              style: const TextStyle(
                color: AppColors.infoBlue,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  version.mimeType,
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 13),
                ),
                Text(
                  '${version.fileSizeDisplay} · ${dateFormatter.format(version.createdAt)}',
                  style: const TextStyle(
                      color: AppColors.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onPreview,
            icon: const Icon(Icons.visibility_outlined,
                color: AppColors.accent, size: 20),
            style: IconButton.styleFrom(
              minimumSize: const Size(44, 44),
            ),
          ),
          IconButton(
            onPressed: onDownload,
            icon: const Icon(Icons.download_outlined,
                color: AppColors.accent, size: 20),
            style: IconButton.styleFrom(
              minimumSize: const Size(44, 44),
            ),
          ),
        ],
      ),
    );
  }
}

class _RetentionDisposalWidget extends ConsumerStatefulWidget {
  const _RetentionDisposalWidget({required this.document});
  final DocumentDto document;

  @override
  ConsumerState<_RetentionDisposalWidget> createState() => _RetentionDisposalWidgetState();
}

class _RetentionDisposalWidgetState extends ConsumerState<_RetentionDisposalWidget> {
  bool _isProcessing = false;

  Future<void> _placeHold() async {
    final reasonController = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceMedium,
        title: const Text('Đặt lệnh phong tỏa pháp lý (Legal Hold)', style: TextStyle(color: AppColors.textPrimary)),
        content: TextField(
          controller: reasonController,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(
            labelText: 'Lý do phong tỏa *',
            labelStyle: TextStyle(color: AppColors.textMuted),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () {
              if (reasonController.text.trim().isNotEmpty) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );

    if (result == true) {
      setState(() => _isProcessing = true);
      try {
        final repo = ref.read(retentionDisposalRepositoryProvider);
        await repo.placeHold(documentId: widget.document.id, reason: reasonController.text.trim());
        ref.invalidate(documentHoldsProvider(widget.document.id));
        if (mounted) AppSnackbar.showSuccess(context, 'Đã đặt lệnh phong tỏa Legal Hold thành công');
      } on AppError catch (e) {
        if (mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
      } finally {
        if (mounted) setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _releaseHold(String holdId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceMedium,
        title: const Text('Giải tỏa phong tỏa', style: TextStyle(color: AppColors.textPrimary)),
        content: const Text('Bạn có chắc chắn muốn gỡ bỏ phong tỏa tài liệu này?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.successGreen),
            child: const Text('Giải tỏa', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isProcessing = true);
      try {
        final repo = ref.read(retentionDisposalRepositoryProvider);
        await repo.releaseHold(holdId);
        ref.invalidate(documentHoldsProvider(widget.document.id));
        if (mounted) AppSnackbar.showSuccess(context, 'Đã giải tỏa phong tỏa tài liệu');
      } on AppError catch (e) {
        if (mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
      } finally {
        if (mounted) setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _approveDisposal() async {
    final reasonController = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceMedium,
        title: const Text('Phê duyệt tiêu hủy', style: TextStyle(color: AppColors.textPrimary)),
        content: TextField(
          controller: reasonController,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: const InputDecoration(
            labelText: 'Lý do phê duyệt *',
            labelStyle: TextStyle(color: AppColors.textMuted),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () {
              if (reasonController.text.trim().isNotEmpty) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('Phê duyệt'),
          ),
        ],
      ),
    );

    if (result == true) {
      setState(() => _isProcessing = true);
      try {
        final repo = ref.read(retentionDisposalRepositoryProvider);
        await repo.approveDisposal(documentId: widget.document.id, reason: reasonController.text.trim());
        ref.invalidate(documentDetailProvider(widget.document.id));
        if (mounted) AppSnackbar.showSuccess(context, 'Đã phê duyệt tiêu hủy tài liệu');
      } on AppError catch (e) {
        if (mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
      } finally {
        if (mounted) setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _executeDisposal() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceMedium,
        title: const Text('Thực thi tiêu hủy', style: TextStyle(color: AppColors.textPrimary)),
        content: const Text('CẢNH BÁO: Hành động này sẽ tiêu hủy vĩnh viễn tài liệu khỏi hệ thống. Không thể khôi phục. Bạn có chắc chắn muốn tiếp tục?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.alertRed),
            child: const Text('Thực thi tiêu hủy', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _isProcessing = true);
      try {
        final repo = ref.read(retentionDisposalRepositoryProvider);
        await repo.executeDisposal(documentId: widget.document.id);
        ref.invalidate(documentDetailProvider(widget.document.id));
        if (mounted) AppSnackbar.showSuccess(context, 'Đã thực thi tiêu hủy tài liệu thành công');
      } on AppError catch (e) {
        if (mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
      } finally {
        if (mounted) setState(() => _isProcessing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final holdsAsync = ref.watch(documentHoldsProvider(widget.document.id));
    final currentUser = ref.watch(currentUserProvider);
    final canManageHold = currentUser?.isEmployee == true;
    final canApproveDisposal = currentUser?.capabilities.contains('DISPOSAL_APPROVE') == true || currentUser?.isAdmin == true;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceMedium,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Lệnh phong tỏa (Legal Holds)',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              if (canManageHold && !_isProcessing)
                TextButton.icon(
                  onPressed: _placeHold,
                  icon: const Icon(Icons.lock_rounded, size: 14),
                  label: const Text('Đặt phong tỏa', style: TextStyle(fontSize: 12)),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.warningOrange,
                    padding: EdgeInsets.zero,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          holdsAsync.when(
            loading: () => const Center(child: AppLoadingIndicator()),
            error: (err, _) => Text('Lỗi: $err', style: const TextStyle(color: AppColors.alertRed, fontSize: 12)),
            data: (holds) {
              final activeHolds = holds.where((h) => !h.isReleased).toList();
              if (activeHolds.isEmpty) {
                return const Text(
                  'Không có lệnh phong tỏa Legal Hold hoạt động đối với tài liệu này.',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                );
              }
              return Column(
                children: activeHolds.map<Widget>((h) {
                  final placedBy = h.placedBy;
                  final isPlacer = placedBy == currentUser?.id;
                  final isReleased = h.isReleased;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLight,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.warningOrange.withValues(alpha: 0.3), width: 0.5),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.warning_amber_rounded, color: AppColors.warningOrange, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Lý do: ${h.reason}',
                                style: const TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Bởi: ${placedBy.length >= 8 ? placedBy.substring(0, 8) : placedBy} vào ${DateFormat('dd/MM/yyyy').format(h.placedAt)}',
                                style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        if (isPlacer && !isReleased && !_isProcessing)
                          TextButton(
                            onPressed: () => _releaseHold(h.id),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.successGreen,
                              padding: EdgeInsets.zero,
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('Giải tỏa', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
          if (widget.document.status == DocumentStatus.disposedEligible) ...[
            const SizedBox(height: 16),
            const Divider(color: AppColors.border, height: 1),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.alertRed.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.alertRed.withValues(alpha: 0.3), width: 0.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.delete_forever_rounded, color: AppColors.alertRed, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'Đủ điều kiện tiêu hủy',
                        style: TextStyle(color: AppColors.alertRed, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Tài liệu này đã kết thúc thời hạn lưu trữ và đủ điều kiện tiêu hủy khỏi hệ thống.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                  if (canApproveDisposal && !_isProcessing) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _approveDisposal,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.warningOrange,
                              minimumSize: const Size(0, 36),
                            ),
                            child: const Text('Phê duyệt tiêu hủy', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _executeDisposal,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.alertRed,
                              minimumSize: const Size(0, 36),
                            ),
                            child: const Text('Thực thi tiêu hủy', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}



class _MetaCard extends StatelessWidget {
  const _MetaCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceMedium,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(children: children),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow(
      {required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(icon, size: 15, color: AppColors.textMuted),
          const SizedBox(width: 10),
          SizedBox(
            width: 80,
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
                    fontSize: 14,
                    fontFamily: 'Inter')),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontFamily: 'Inter',
        fontSize: 13,
        fontWeight: FontWeight.w700,
        color: AppColors.textMuted,
        letterSpacing: 1,
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class SelectTaskSheet extends ConsumerStatefulWidget {
  const SelectTaskSheet({super.key, required this.title});
  final String title;

  @override
  ConsumerState<SelectTaskSheet> createState() => _SelectTaskSheetState();
}

class _SelectTaskSheetState extends ConsumerState<SelectTaskSheet> {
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
              const Icon(Icons.task_alt_rounded,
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
              hintText: 'Tìm kiếm nhiệm vụ theo tiêu đề...',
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
                final tasksAsync = ref.watch(userTasksListProvider);
                return tasksAsync.when(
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
                          'Không thể tải danh sách nhiệm vụ (${err.toString()})',
                          style: const TextStyle(
                              color: AppColors.alertRed, fontSize: 13),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: () => ref.invalidate(userTasksListProvider),
                          icon: const Icon(Icons.refresh_rounded, size: 16),
                          label: const Text('Thử lại'),
                        ),
                      ],
                    ),
                  ),
                  data: (tasks) {
                    final filtered = tasks.where((t) {
                      if (_searchQuery.isEmpty) return true;
                      return t.title.toLowerCase().contains(_searchQuery) ||
                          t.id.toLowerCase().contains(_searchQuery);
                    }).toList();

                    if (filtered.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Text(
                            tasks.isEmpty
                                ? 'Bạn chưa được giao hoặc chưa tạo nhiệm vụ nào.'
                                : 'Không tìm thấy nhiệm vụ nào khớp với "$_searchQuery".',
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
                        final task = filtered[index];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppColors.accent.withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.task_alt_rounded,
                              color: AppColors.accent,
                              size: 18,
                            ),
                          ),
                          title: Text(
                            task.title,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                          subtitle: Text(
                            'Trạng thái: ${task.status.displayLabel} • ID: ${task.id.substring(0, 8)}',
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 13,
                            ),
                          ),
                          onTap: () => Navigator.pop(context, task),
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
