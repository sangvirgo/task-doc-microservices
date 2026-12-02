// lib/features/documents/upload_document_screen.dart

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/errors/app_error.dart';
import '../../core/models/document_model.dart';
import '../../shared/app_theme.dart';
import '../../shared/widgets/app_snackbar.dart';
import 'document_list_screen.dart';
import 'documents_repository.dart';

class UploadDocumentScreen extends ConsumerStatefulWidget {
  const UploadDocumentScreen({super.key});

  @override
  ConsumerState<UploadDocumentScreen> createState() =>
      _UploadDocumentScreenState();
}

class _UploadDocumentScreenState
    extends ConsumerState<UploadDocumentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _typeController = TextEditingController();

  PlatformFile? _selectedFile;
  SecurityLevel _securityLevel = SecurityLevel.internal;
  bool _declaredStateSecret = false;
  bool _isUploading = false;
  double _uploadProgress = 0;
  CancelToken? _cancelToken;

  String _selectedType = 'REPORT';
  bool _isCustomType = false;

  @override
  void initState() {
    super.initState();
    _typeController.text = _selectedType;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _typeController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.any,
      allowMultiple: false,
    );
    if (result != null && result.files.isNotEmpty) {
      final file = result.files.first;
      // Client-side size check
      if ((file.size) > 10 * 1024 * 1024) {
        if (mounted) {
          AppSnackbar.showError(context, 'Tệp vượt quá giới hạn 10MB');
        }
        return;
      }
      setState(() => _selectedFile = file);
    }
  }

  Future<void> _upload() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedFile == null) {
      AppSnackbar.showError(context, 'Vui lòng chọn một tệp');
      return;
    }
    if (_declaredStateSecret) {
      AppSnackbar.showError(
          context, 'Không thể tải lên tài liệu chứa bí mật nhà nước');
      return;
    }

    setState(() {
      _isUploading = true;
      _uploadProgress = 0;
    });
    _cancelToken = CancelToken();

    try {
      final user = ref.read(currentUserProvider);
      if (user == null) throw const AuthError(message: 'Not authenticated');

      final repo = ref.read(documentsRepositoryProvider);
      await repo.uploadDocument(
        file: File(_selectedFile!.path!),
        request: UploadDocumentRequest(
          title: _titleController.text.trim(),
          documentType: _typeController.text.trim(),
          ownerId: user.id,
          securityLevel: _securityLevel,
          declaredStateSecret: _declaredStateSecret,
        ),
        onProgress: (sent, total) {
          if (total > 0) {
            setState(() => _uploadProgress = sent / total);
          }
        },
        cancelToken: _cancelToken,
      );

      // Clean up selected file reference
      setState(() => _selectedFile = null);

      ref.invalidate(documentListProvider);

      if (mounted) {
        AppSnackbar.showSuccess(context, 'Tải lên tài liệu thành công');
        context.pop();
      }
    } on AppError catch (e) {
      if (mounted) {
        AppSnackbar.showError(context, errorDisplayMessage(e));
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
          _uploadProgress = 0;
          _cancelToken = null;
        });
      }
    }
  }

  void _cancel() {
    _cancelToken?.cancel('User cancelled upload');
    setState(() {
      _isUploading = false;
      _uploadProgress = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceDarkest,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceDark,
        title: const Text('Tải lên tài liệu'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: _isUploading ? null : () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── File picker ─────────────────────────────────────────
                _FilePicker(
                  selectedFile: _selectedFile,
                  onPick: _isUploading ? null : _pickFile,
                ).animate().fadeIn(),

                const SizedBox(height: 24),

                // ── Title ───────────────────────────────────────────────
                TextFormField(
                  controller: _titleController,
                  style: const TextStyle(color: AppColors.textPrimary),
                  decoration: const InputDecoration(
                    labelText: 'Tiêu đề tài liệu *',
                    prefixIcon: Icon(Icons.title_rounded,
                        color: AppColors.textMuted, size: 20),
                  ),
                  validator: (v) =>
                      (v == null || v.isEmpty) ? 'Vui lòng nhập tiêu đề' : null,
                ).animate().fadeIn(delay: 50.ms),

                const SizedBox(height: 16),

                // ── Type Dropdown ────────────────────────────────────────
                DropdownButtonFormField<String>(
                  dropdownColor: AppColors.surfaceMedium,
                  initialValue: _selectedType,
                  decoration: const InputDecoration(
                    labelText: 'Loại tài liệu *',
                    prefixIcon: Icon(Icons.label_outline_rounded,
                        color: AppColors.textMuted, size: 20),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'REPORT', child: Text('Báo cáo (REPORT)')),
                    DropdownMenuItem(value: 'CONTRACT', child: Text('Hợp đồng (CONTRACT)')),
                    DropdownMenuItem(value: 'MEMO', child: Text('Bản ghi nhớ (MEMO)')),
                    DropdownMenuItem(value: 'INVOICE', child: Text('Hóa đơn (INVOICE)')),
                    DropdownMenuItem(value: 'POLICY', child: Text('Chính sách (POLICY)')),
                    DropdownMenuItem(value: 'SPECIFICATION', child: Text('Đặc tả (SPECIFICATION)')),
                    DropdownMenuItem(value: 'CUSTOM', child: Text('Khác...')),
                  ],
                  onChanged: _isUploading
                      ? null
                      : (val) {
                          if (val != null) {
                            setState(() {
                              _selectedType = val;
                              _isCustomType = val == 'CUSTOM';
                              if (!_isCustomType) {
                                _typeController.text = val;
                              } else {
                                _typeController.text = '';
                              }
                            });
                          }
                        },
                ).animate().fadeIn(delay: 100.ms),

                if (_isCustomType) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _typeController,
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: const InputDecoration(
                      labelText: 'Nhập loại tài liệu khác *',
                      hintText: 'ví dụ: LETTER, RESUME, SLIDES',
                      prefixIcon: Icon(Icons.edit_outlined,
                          color: AppColors.textMuted, size: 20),
                    ),
                    validator: (v) => (v == null || v.isEmpty)
                        ? 'Vui lòng nhập loại tài liệu tùy chỉnh'
                        : null,
                    enabled: !_isUploading,
                  ).animate().fadeIn(delay: 50.ms),
                ],

                const SizedBox(height: 20),

                // ── Security Level ──────────────────────────────────────
                const Text(
                  'MỨC ĐỘ BẢO MẬT',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: SecurityLevel.values
                      .map((l) => _SecurityLevelOption(
                            level: l,
                            isSelected: _securityLevel == l,
                            onTap: _isUploading
                                ? null
                                : () =>
                                    setState(() => _securityLevel = l),
                          ))
                      .toList(),
                ).animate().fadeIn(delay: 150.ms),

                const SizedBox(height: 20),

                // ── State secret warning ────────────────────────────────
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.alertRed.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: AppColors.alertRed.withValues(alpha: 0.2),
                        width: 0.5),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded,
                          color: AppColors.alertRed, size: 18),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'KHÔNG ĐƯỢC tải lên tài liệu chứa bí mật nhà nước. Khai báo điều này sẽ từ chối việc tải lên.',
                          style: TextStyle(
                              color: AppColors.alertRed,
                              fontSize: 12,
                              fontFamily: 'Inter'),
                        ),
                      ),
                      Switch(
                        value: _declaredStateSecret,
                        onChanged: _isUploading
                            ? null
                            : (v) =>
                                setState(() => _declaredStateSecret = v),
                        activeThumbColor: AppColors.alertRed,
                      ),
                    ],
                  ),
                ).animate().fadeIn(delay: 200.ms),

                const SizedBox(height: 28),

                // ── Upload button / progress ────────────────────────────
                if (_isUploading)
                  _UploadProgressWidget(
                    progress: _uploadProgress,
                    onCancel: _cancel,
                  )
                else
                  ElevatedButton.icon(
                    onPressed:
                        _selectedFile != null ? _upload : null,
                    icon: const Icon(Icons.cloud_upload_rounded, size: 20),
                    label: const Text('Tải lên tài liệu'),
                  ).animate().fadeIn(delay: 250.ms),

                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── File Picker Widget ─────────────────────────────────────────────────────

class _FilePicker extends StatelessWidget {
  const _FilePicker({required this.selectedFile, required this.onPick});

  final PlatformFile? selectedFile;
  final VoidCallback? onPick;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPick,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: selectedFile != null
              ? AppColors.successGreen.withValues(alpha: 0.08)
              : AppColors.surfaceMedium,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selectedFile != null
                ? AppColors.successGreen.withValues(alpha: 0.4)
                : AppColors.border,
            width: selectedFile != null ? 1 : 0.5,
            style: selectedFile == null ? BorderStyle.solid : BorderStyle.solid,
          ),
        ),
        child: Column(
          children: [
            Icon(
              selectedFile != null
                  ? Icons.check_circle_rounded
                  : Icons.upload_file_rounded,
              size: 40,
              color: selectedFile != null
                  ? AppColors.successGreen
                  : AppColors.textMuted,
            ),
            const SizedBox(height: 12),
            Text(
              selectedFile != null
                  ? selectedFile!.name
                  : 'Nhấp để chọn tệp',
              style: TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: selectedFile != null
                    ? AppColors.textPrimary
                    : AppColors.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
            if (selectedFile != null) ...[
              const SizedBox(height: 4),
              Text(
                _formatSize(selectedFile!.size),
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 12),
              ),
            ],
            if (selectedFile == null) ...[
              const SizedBox(height: 4),
              const Text(
                'Max 10MB',
                style: TextStyle(
                    color: AppColors.textMuted, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '${bytes}B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)}KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)}MB';
  }
}

// ── Security Level Option ──────────────────────────────────────────────────

class _SecurityLevelOption extends StatelessWidget {
  const _SecurityLevelOption({
    required this.level,
    required this.isSelected,
    required this.onTap,
  });

  final SecurityLevel level;
  final bool isSelected;
  final VoidCallback? onTap;

  Color get _color => switch (level) {
        SecurityLevel.public => AppColors.secPublic,
        SecurityLevel.internal => AppColors.secInternal,
        SecurityLevel.confidential => AppColors.secConfidential,
        SecurityLevel.restricted => AppColors.secRestricted,
      };

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color:
              isSelected ? _color.withValues(alpha: 0.15) : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? _color : AppColors.border,
            width: isSelected ? 1.5 : 0.5,
          ),
        ),
        child: Text(
          level.displayLabel,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            fontWeight:
                isSelected ? FontWeight.w600 : FontWeight.w400,
            color: isSelected ? _color : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

// ── Upload Progress Widget ─────────────────────────────────────────────────

class _UploadProgressWidget extends StatelessWidget {
  const _UploadProgressWidget({
    required this.progress,
    required this.onCancel,
  });

  final double progress;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              progress > 0
                  ? 'Đang tải lên… ${(progress * 100).toStringAsFixed(0)}%'
                  : 'Đang chuẩn bị tải lên…',
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 13),
            ),
            TextButton(
              onPressed: onCancel,
              child: const Text('Hủy',
                  style: TextStyle(color: AppColors.alertRed)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress > 0 ? progress : null,
            backgroundColor: AppColors.surfaceLight,
            valueColor: const AlwaysStoppedAnimation(AppColors.accent),
            minHeight: 6,
          ),
        ),
      ],
    );
  }
}
