// lib/features/documents/document_preview_screen.dart

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/errors/app_error.dart';
import '../../shared/app_theme.dart';
import '../../shared/widgets/loading_widget.dart';
import 'documents_repository.dart';

class DocumentPreviewScreen extends ConsumerStatefulWidget {
  const DocumentPreviewScreen({
    super.key,
    required this.documentId,
    required this.version,
    required this.title,
    this.taskId,
  });

  final String documentId;
  final int version;
  final String title;
  final String? taskId;

  @override
  ConsumerState<DocumentPreviewScreen> createState() => _DocumentPreviewScreenState();
}

class _DocumentPreviewScreenState extends ConsumerState<DocumentPreviewScreen> {
  String? _sessionId;
  int _pageCount = 0;
  bool _isLoading = true;
  String? _errorMessage;
  late final PageController _pageController;
  int _currentPage = 1;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _initPreviewSession();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _cleanupSession();
    super.dispose();
  }

  Future<void> _initPreviewSession() async {
    try {
      final repo = ref.read(documentsRepositoryProvider);
      final session = await repo.createPreviewSession(
        widget.documentId,
        version: widget.version,
        taskId: widget.taskId,
      );
      if (mounted) {
        setState(() {
          _sessionId = session.id;
          _pageCount = session.pageCount;
          _isLoading = false;
        });
      }
    } on AppError catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = errorDisplayMessage(e);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _cleanupSession() async {
    if (_sessionId != null) {
      try {
        final repo = ref.read(documentsRepositoryProvider);
        await repo.revokePreviewSession(
          widget.documentId,
          version: widget.version,
          sessionId: _sessionId!,
        );
      } catch (_) {
        // Silently ignore revocation errors on cleanup
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black, // Dark mode for preview screen
      appBar: AppBar(
        backgroundColor: AppColors.surfaceDark,
        foregroundColor: Colors.white,
        title: Text(
          widget.title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (_pageCount > 0)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Text(
                  'Trang $_currentPage/$_pageCount',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const AppLoadingScreen(message: 'Đang chuẩn bị phiên xem trước bảo mật…')
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline_rounded, color: AppColors.alertRed, size: 48),
                        const SizedBox(height: 16),
                        Text(
                          _errorMessage!,
                          style: const TextStyle(color: Colors.white, fontSize: 14),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _isLoading = true;
                              _errorMessage = null;
                            });
                            _initPreviewSession();
                          },
                          child: const Text('Thử lại'),
                        ),
                      ],
                    ),
                  ),
                )
              : _pageCount == 0
                  ? const Center(
                      child: Text(
                        'Tài liệu này không có trang để xem trước.',
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                    )
                  : Column(
                      children: [
                        Expanded(
                          child: PageView.builder(
                            controller: _pageController,
                            itemCount: _pageCount,
                            onPageChanged: (page) {
                              setState(() => _currentPage = page + 1);
                            },
                            itemBuilder: (context, index) {
                              return _PreviewPageItem(
                                documentId: widget.documentId,
                                version: widget.version,
                                sessionId: _sessionId!,
                                page: index + 1,
                              );
                            },
                          ),
                        ),
                        Container(
                          color: AppColors.surfaceDark,
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white),
                                onPressed: _currentPage > 1
                                    ? () => _pageController.previousPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut)
                                    : null,
                              ),
                              const Text(
                                'Bảo mật bởi C17 Gateway',
                                style: TextStyle(color: AppColors.textMuted, fontSize: 11, fontStyle: FontStyle.italic),
                              ),
                              IconButton(
                                icon: const Icon(Icons.arrow_forward_ios_rounded, color: Colors.white),
                                onPressed: _currentPage < _pageCount
                                    ? () => _pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut)
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
    );
  }
}

class _PreviewPageItem extends ConsumerStatefulWidget {
  const _PreviewPageItem({
    required this.documentId,
    required this.version,
    required this.sessionId,
    required this.page,
  });

  final String documentId;
  final int version;
  final String sessionId;
  final int page;

  @override
  ConsumerState<_PreviewPageItem> createState() => _PreviewPageItemState();
}

class _PreviewPageItemState extends ConsumerState<_PreviewPageItem> {
  String? _localImagePath;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _downloadPage();
  }

  Future<void> _downloadPage() async {
    try {
      final dir = await getTemporaryDirectory();
      final savePath = '${dir.path}/preview_${widget.documentId}_v${widget.version}_s${widget.sessionId}_p${widget.page}.png';

      // Check if already downloaded
      if (await File(savePath).exists()) {
        if (mounted) {
          setState(() {
            _localImagePath = savePath;
            _isLoading = false;
          });
        }
        return;
      }

      final repo = ref.read(documentsRepositoryProvider);
      await repo.getPreviewPage(
        documentId: widget.documentId,
        version: widget.version,
        sessionId: widget.sessionId,
        page: widget.page,
        savePath: savePath,
      );

      if (mounted) {
        setState(() {
          _localImagePath = savePath;
          _isLoading = false;
        });
      }
    } on AppError catch (e) {
      if (mounted) {
        setState(() {
          _error = errorDisplayMessage(e);
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: AppLoadingIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.broken_image_rounded, color: AppColors.alertRed, size: 40),
              const SizedBox(height: 10),
              Text(
                'Lỗi tải trang ${widget.page}: $_error',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
                textAlign: TextAlign.center,
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    _isLoading = true;
                    _error = null;
                  });
                  _downloadPage();
                },
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
      );
    }

    return InteractiveViewer(
      minScale: 0.5,
      maxScale: 3.0,
      child: Center(
        child: Image.file(
          File(_localImagePath!),
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
