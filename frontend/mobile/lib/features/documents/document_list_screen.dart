// lib/features/documents/document_list_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/errors/app_error.dart';
import '../../core/models/document_model.dart';
import '../../shared/app_theme.dart';
import '../../shared/widgets/decorative_patterns.dart';
import '../../shared/widgets/empty_state_widget.dart';
import '../../shared/widgets/error_widget.dart';
import '../../shared/widgets/loading_widget.dart';
import '../../shared/widgets/security_level_badge.dart';
import 'documents_repository.dart';

// ── Provider ───────────────────────────────────────────────────────────────

final documentListProvider =
    FutureProvider.family<List<DocumentDto>, String?>((ref, ownerId) async {
  final repo = ref.read(documentsRepositoryProvider);
  return repo.listDocuments(ownerId: ownerId);
});

// ── Screen ─────────────────────────────────────────────────────────────────

class DocumentListScreen extends ConsumerStatefulWidget {
  const DocumentListScreen({super.key});

  @override
  ConsumerState<DocumentListScreen> createState() =>
      _DocumentListScreenState();
}

class _DocumentListScreenState
    extends ConsumerState<DocumentListScreen> {
  String _searchQuery = '';
  SecurityLevel? _filterLevel;
  bool _showMineOnly = true;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final docsAsync =
        ref.watch(documentListProvider(_showMineOnly ? user?.id : null));

    return Scaffold(
      backgroundColor: AppColors.surfaceDarkest,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceDark,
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
                  color: AppColors.slackCyan,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'kho-tài-liệu',
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
                Text(
                  'Kho lưu trữ tệp bảo mật',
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
          if (user?.isEmployee ?? false)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton(
                onPressed: () => context.push('/documents/upload'),
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    gradient: AppGradients.primaryButton,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: AppShadows.primaryGlow,
                  ),
                  child: const Icon(
                    Icons.upload_file_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                tooltip: 'Tải lên tài liệu',
              ),
            ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(116),
          child: Column(
            children: [
              // Search bar
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: TextField(
                  onChanged: (v) => setState(() => _searchQuery = v),
                  style: const TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    color: AppColors.textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Tìm tiêu đề, thể loại hoặc từ khóa…',
                    hintStyle: const TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      color: AppColors.textMuted,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.slackCyan,
                      size: 22,
                    ),
                    fillColor: AppColors.surfaceLight,
                    filled: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    contentPadding:
                        const EdgeInsets.symmetric(vertical: 12),
                    isDense: true,
                  ),
                ),
              ),

              // Security level filter chips
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                  children: [
                    _FilterChip(
                      label: 'Tất cả tệp',
                      icon: Icons.grid_view_rounded,
                      isSelected: _filterLevel == null,
                      onTap: () => setState(() => _filterLevel = null),
                    ),
                    ...SecurityLevel.values.map((l) => _FilterChip(
                          label: l.displayLabel,
                          icon: Icons.shield_outlined,
                          isSelected: _filterLevel == l,
                          onTap: () =>
                              setState(() => _filterLevel = l),
                        )),
                  ],
                ),
              ),

              // Scope filter: Mine vs All
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    _ScopeChip(
                      label: 'Tài liệu của tôi',
                      icon: Icons.person_rounded,
                      isSelected: _showMineOnly,
                      onTap: () => setState(() => _showMineOnly = true),
                    ),
                    const SizedBox(width: 8),
                    _ScopeChip(
                      label: 'Tất cả tài liệu',
                      icon: Icons.public_rounded,
                      isSelected: !_showMineOnly,
                      onTap: () => setState(() => _showMineOnly = false),
                    ),
                  ],
                ),
              ),

              const Divider(height: 1, color: AppColors.divider),
            ],
          ),
        ),
      ),
      body: DotGridBackground(
        child: RefreshIndicator(
          color: AppColors.accent,
          backgroundColor: AppColors.surfaceMedium,
          onRefresh: () async => ref.invalidate(
              documentListProvider(_showMineOnly ? user?.id : null)),
          child: docsAsync.when(
            loading: () => const ShimmerCardList(count: 6),
            error: (err, _) => AppErrorWidget(
              error: err is AppError
                  ? err
                  : UnknownError(message: err.toString()),
              onRetry: () => ref.invalidate(
                  documentListProvider(_showMineOnly ? user?.id : null)),
            ),
            data: (docs) {
              final filtered = docs
                  .where((d) =>
                      (_filterLevel == null || d.securityLevel == _filterLevel) &&
                      (d.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                          d.documentType.toLowerCase().contains(_searchQuery.toLowerCase())))
                  .toList();

              if (filtered.isEmpty) {
                return EmptyStateWidget(
                  icon: Icons.folder_open_outlined,
                  title: 'Không tìm thấy tài liệu',
                  subtitle: _searchQuery.isNotEmpty
                      ? 'Không có tài liệu nào khớp với "$_searchQuery".'
                      : 'Chưa có tài liệu nào trong kho lưu trữ không gian làm việc.',
                  action: (user?.isEmployee ?? false)
                      ? () => context.push('/documents/upload')
                      : null,
                  actionLabel: 'Tải lên tài liệu',
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.only(top: 12, bottom: 100),
                itemCount: filtered.length,
                itemBuilder: (_, i) => _DocumentCard(
                  document: filtered[i],
                  onTap: () => context.push('/documents/${filtered[i].id}'),
                ).animate().fadeIn(
                      delay: Duration(milliseconds: i * 35),
                      duration: 250.ms,
                    ),
              );
            },
          ),
        ),
      ),
    );
  }
}

// ── Document Card ──────────────────────────────────────────────────────────

class _DocumentCard extends StatelessWidget {
  const _DocumentCard({required this.document, required this.onTap});

  final DocumentDto document;
  final VoidCallback onTap;

  Color get _fileColor {
    final type = document.documentType.toLowerCase();
    if (type.contains('pdf')) return AppColors.slackRed;
    if (type.contains('doc') || type.contains('word')) return AppColors.slackCyan;
    if (type.contains('xls') || type.contains('sheet')) return AppColors.slackGreen;
    if (type.contains('ppt') || type.contains('present')) return AppColors.accent;
    if (type.contains('image') || type.contains('png') || type.contains('jpg')) {
      return AppColors.primaryBright;
    }
    return AppColors.slackCyan;
  }

  IconData get _fileIcon {
    final type = document.documentType.toLowerCase();
    if (type.contains('pdf')) return Icons.picture_as_pdf_rounded;
    if (type.contains('doc') || type.contains('word')) return Icons.description_rounded;
    if (type.contains('xls') || type.contains('sheet')) return Icons.table_chart_rounded;
    if (type.contains('ppt') || type.contains('present')) return Icons.slideshow_rounded;
    if (type.contains('image') || type.contains('png') || type.contains('jpg')) {
      return Icons.image_rounded;
    }
    return Icons.insert_drive_file_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final dateFormatter = DateFormat('MMM d, yyyy');
    final fileColor = _fileColor;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: GlassCard(
        padding: const EdgeInsets.all(14),
        borderRadius: 16,
        borderColor: AppColors.border,
        onTap: onTap,
        child: Row(
          children: [
            // High-Tech File Badge Icon
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: fileColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: fileColor.withValues(alpha: 0.35),
                  width: 1.2,
                ),
              ),
              child: Center(
                child: Icon(
                  _fileIcon,
                  color: fileColor,
                  size: 25,
                ),
              ),
            ),
            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    document.title,
                    style: const TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    document.documentType.toUpperCase(),
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: fileColor,
                      letterSpacing: 0.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      SecurityLevelBadge(level: document.securityLevel),
                      const SizedBox(width: 8),
                      Text(
                        'v${document.currentVersion} • ${dateFormatter.format(document.updatedAt)}',
                        style: const TextStyle(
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

            Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: AppColors.border, width: 0.8),
              ),
              child: const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Filter Chip ────────────────────────────────────────────────────────────

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary.withValues(alpha: 0.12)
                : AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? AppColors.primary : AppColors.border,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 14,
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontSize: 11.5,
                  fontWeight:
                      isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? AppColors.primary : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -- Scope Chip --

class _ScopeChip extends StatelessWidget {
  const _ScopeChip({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.slackCyan.withValues(alpha: 0.12)
              : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.slackCyan : AppColors.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 13,
              color: isSelected
                  ? AppColors.slackCyan
                  : AppColors.textSecondary,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontSize: 11.5,
                fontWeight:
                    isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? AppColors.slackCyan
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
