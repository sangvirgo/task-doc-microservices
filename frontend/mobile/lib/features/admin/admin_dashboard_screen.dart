import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/errors/app_error.dart';
import '../../core/models/user_model.dart';
import '../../shared/app_theme.dart';
import '../../shared/widgets/app_snackbar.dart';
import '../../shared/widgets/decorative_patterns.dart';
import '../../shared/widgets/empty_state_widget.dart';
import '../../shared/widgets/error_widget.dart';
import '../../shared/widgets/loading_widget.dart';
import 'admin_models.dart';
import 'admin_repository.dart';

final adminDashboardProvider = FutureProvider<AdminDashboardDto>((ref) {
  return ref.read(adminRepositoryProvider).loadDashboard();
});

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dashboardAsync = ref.watch(adminDashboardProvider);

    return Scaffold(
      backgroundColor: AppColors.surfaceDarkest,
      appBar: AppBar(
        backgroundColor: AppColors.surfaceDark,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                gradient: AppGradients.accentButton,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.admin_panel_settings_rounded,
                color: Colors.white,
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Quản trị hệ thống',
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  'Người dùng, an toàn, hạ tầng & kiểm toán',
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
            onPressed: () => ref.invalidate(adminDashboardProvider),
            tooltip: 'Làm mới',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(icon: Icon(Icons.people_alt_rounded, size: 18), text: 'Người dùng'),
            Tab(icon: Icon(Icons.shield_rounded, size: 18), text: 'Bảo mật'),
            Tab(icon: Icon(Icons.hub_rounded, size: 18), text: 'Hạ tầng & Khóa'),
            Tab(icon: Icon(Icons.receipt_long_rounded, size: 18), text: 'Kiểm toán'),
          ],
        ),
      ),
      body: DotGridBackground(
        child: RefreshIndicator(
          color: AppColors.primary,
          backgroundColor: AppColors.surfaceMedium,
          onRefresh: () async => ref.invalidate(adminDashboardProvider),
          child: dashboardAsync.when(
            loading: () => const ShimmerCardList(count: 7),
            error: (err, _) => AppErrorWidget(
              error: err is AppError ? err : UnknownError(message: err.toString()),
              onRetry: () => ref.invalidate(adminDashboardProvider),
            ),
            data: (dashboard) => TabBarView(
              controller: _tabController,
              children: [
                _UsersTab(dashboard: dashboard),
                _SecurityTab(dashboard: dashboard),
                _InfraTab(dashboard: dashboard),
                _AuditTab(dashboard: dashboard),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// 1. USERS TAB
// ══════════════════════════════════════════════════════════════════════════════

class _UsersTab extends ConsumerWidget {
  const _UsersTab({required this.dashboard});

  final AdminDashboardDto dashboard;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = dashboard.users.where((u) => !u.isLocked).length;
    final locked = dashboard.users.where((u) => u.isLocked).length;
    final employees = dashboard.users.where((u) => u.isEmployee).length;
    final admins = dashboard.users.where((u) => u.isAdmin).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
      children: [
        _MetricGrid(metrics: [
          _Metric('Hoạt động', active.toString(), Icons.check_circle_rounded, AppColors.successGreen),
          _Metric('Đã khóa', locked.toString(), Icons.lock_rounded, AppColors.alertRed),
          _Metric('Nhân viên', employees.toString(), Icons.badge_rounded, AppColors.infoBlue),
          _Metric('Quản trị viên', admins.toString(), Icons.admin_panel_settings_rounded, AppColors.primaryLight),
        ]),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const _SectionTitle('Danh sách người dùng'),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () => _showCreateUserSheet(context, ref),
              icon: const Icon(Icons.person_add_rounded, size: 16),
              label: const Text('Thêm người dùng', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        if (dashboard.users.isEmpty)
          const EmptyStateWidget(
            icon: Icons.group_off_outlined,
            title: 'Chưa có người dùng nào',
            subtitle: 'Thêm tài khoản nhân viên hoặc quản trị viên đầu tiên.',
          )
        else
          ...dashboard.users.map((u) => _UserCard(user: u)),
      ],
    );
  }

  Future<void> _showCreateUserSheet(BuildContext context, WidgetRef ref) async {
    final emailController = TextEditingController();
    String selectedRole = 'EMPLOYEE';

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceMedium,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Tạo người dùng mới',
                style: TextStyle(fontFamily: 'Plus Jakarta Sans', fontWeight: FontWeight.w800, fontSize: 17),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Địa chỉ Email *',
                  hintText: 'user@example.com',
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                dropdownColor: AppColors.surfaceMedium,
                initialValue: selectedRole,
                items: const [
                  DropdownMenuItem(value: 'EMPLOYEE', child: Text('EMPLOYEE (Nhân viên)')),
                  DropdownMenuItem(value: 'ADMIN', child: Text('ADMIN (Quản trị viên)')),
                ],
                onChanged: (val) {
                  if (val != null) setModalState(() => selectedRole = val);
                },
                decoration: const InputDecoration(labelText: 'Vai trò hệ thống'),
              ),
              const SizedBox(height: 18),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
                onPressed: () async {
                  final email = emailController.text.trim();
                  if (email.isEmpty) return;
                  try {
                    await ref.read(adminRepositoryProvider).createUser(
                          email: email,
                          role: selectedRole,
                        );
                    if (ctx.mounted) Navigator.pop(ctx);
                    ref.invalidate(adminDashboardProvider);
                    if (context.mounted) AppSnackbar.showSuccess(context, 'Đã tạo người dùng thành công.');
                  } on AppError catch (e) {
                    if (context.mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
                  }
                },
                child: const Text('Tạo tài khoản'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UserCard extends ConsumerWidget {
  const _UserCard({required this.user});
  final UserDto user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: user.isAdmin
                    ? AppColors.primaryLight.withValues(alpha: 0.15)
                    : AppColors.slackCyan.withValues(alpha: 0.15),
                child: Icon(
                  user.isAdmin ? Icons.admin_panel_settings_rounded : Icons.person_rounded,
                  color: user.isAdmin ? AppColors.primaryLight : AppColors.slackCyan,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.email,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5, color: AppColors.textPrimary),
                    ),
                    Text(
                      user.role,
                      style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: Icon(
                  user.isLocked ? Icons.lock_rounded : Icons.lock_open_rounded,
                  color: user.isLocked ? AppColors.alertRed : AppColors.successGreen,
                  size: 20,
                ),
                onPressed: () => _toggleLock(context, ref),
                tooltip: user.isLocked ? 'Mở khóa tài khoản' : 'Khóa tài khoản',
              ),
            ],
          ),
          if (user.capabilities.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: user.capabilities.map((c) {
                return Chip(
                  backgroundColor: AppColors.surfaceLight,
                  label: Text(c, style: const TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w700)),
                  deleteIcon: const Icon(Icons.close_rounded, size: 14),
                  onDeleted: () => _revokeCapability(context, ref, c),
                );
              }).toList(),
            ),
          ],
          if (user.isEmployee) ...[
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: () => _showGrantCapabilitySheet(context, ref),
              icon: const Icon(Icons.add_moderator_rounded, size: 16),
              label: const Text('Cấp quyền hạn (Capability)', style: TextStyle(fontSize: 12)),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _toggleLock(BuildContext context, WidgetRef ref) async {
    try {
      final repo = ref.read(adminRepositoryProvider);
      if (user.isLocked) {
        await repo.unlockUser(user.id);
      } else {
        await repo.lockUser(user.id);
      }
      ref.invalidate(adminDashboardProvider);
      if (context.mounted) {
        AppSnackbar.showSuccess(context, user.isLocked ? 'Đã mở khóa người dùng' : 'Đã khóa người dùng');
      }
    } on AppError catch (e) {
      if (context.mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
    }
  }

  Future<void> _revokeCapability(BuildContext context, WidgetRef ref, String capability) async {
    try {
      await ref.read(adminRepositoryProvider).revokeCapability(user.id, capability);
      ref.invalidate(adminDashboardProvider);
      if (context.mounted) AppSnackbar.showSuccess(context, 'Đã thu hồi $capability');
    } on AppError catch (e) {
      if (context.mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
    }
  }

  Future<void> _showGrantCapabilitySheet(BuildContext context, WidgetRef ref) async {
    String selectedCapability = 'ARCHIVE_SUBMIT';
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceMedium,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Cấp quyền hạn cho người dùng', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                dropdownColor: AppColors.surfaceMedium,
                initialValue: selectedCapability,
                items: const [
                  DropdownMenuItem(value: 'ARCHIVE_SUBMIT', child: Text('ARCHIVE_SUBMIT (Nộp lưu trữ)')),
                  DropdownMenuItem(value: 'ARCHIVE_RECEIVE', child: Text('ARCHIVE_RECEIVE (Tiếp nhận lưu trữ)')),
                  DropdownMenuItem(value: 'DISPOSAL_APPROVE', child: Text('DISPOSAL_APPROVE (Phê duyệt tiêu hủy)')),
                ],
                onChanged: (val) {
                  if (val != null) setModalState(() => selectedCapability = val);
                },
                decoration: const InputDecoration(labelText: 'Quyền hạn'),
              ),
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
                onPressed: () async {
                  try {
                    await ref.read(adminRepositoryProvider).grantCapability(user.id, selectedCapability);
                    if (ctx.mounted) Navigator.pop(ctx);
                    ref.invalidate(adminDashboardProvider);
                    if (context.mounted) AppSnackbar.showSuccess(context, 'Đã cấp quyền $selectedCapability');
                  } on AppError catch (e) {
                    if (context.mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
                  }
                },
                child: const Text('Xác nhận cấp quyền'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// 2. SECURITY TAB (Alerts with metadata + Rules with email & delete)
// ══════════════════════════════════════════════════════════════════════════════

class _SecurityTab extends ConsumerStatefulWidget {
  const _SecurityTab({required this.dashboard});
  final AdminDashboardDto dashboard;

  @override
  ConsumerState<_SecurityTab> createState() => _SecurityTabState();
}

class _SecurityTabState extends ConsumerState<_SecurityTab> {
  String _alertFilter = 'ALL'; // ALL | OPEN | RESOLVED | HIGH | CRITICAL

  @override
  Widget build(BuildContext context) {
    final openAlerts = widget.dashboard.alerts.where((a) => a.isOpen).length;
    final highAlerts = widget.dashboard.alerts.where((a) => a.severity == 'HIGH' || a.severity == 'CRITICAL').length;
    final enabledRules = widget.dashboard.rules.where((r) => r.enabled).length;

    var filteredAlerts = widget.dashboard.alerts;
    if (_alertFilter == 'OPEN') {
      filteredAlerts = filteredAlerts.where((a) => a.isOpen).toList();
    } else if (_alertFilter == 'RESOLVED') {
      filteredAlerts = filteredAlerts.where((a) => !a.isOpen).toList();
    } else if (_alertFilter == 'HIGH') {
      filteredAlerts = filteredAlerts.where((a) => a.severity == 'HIGH').toList();
    } else if (_alertFilter == 'CRITICAL') {
      filteredAlerts = filteredAlerts.where((a) => a.severity == 'CRITICAL').toList();
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
      children: [
        _MetricGrid(metrics: [
          _Metric('Cảnh báo mở', openAlerts.toString(), Icons.warning_amber_rounded, AppColors.alertRed),
          _Metric('Cao/Nghiêm trọng', highAlerts.toString(), Icons.priority_high_rounded, AppColors.alertRed),
          _Metric('Quy tắc', widget.dashboard.rules.length.toString(), Icons.rule_rounded, AppColors.infoBlue),
          _Metric('Đang bật', enabledRules.toString(), Icons.toggle_on_rounded, AppColors.successGreen),
        ]),
        const SizedBox(height: 12),

        // ── Security Alerts Section ──────────────────────────────────
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const _SectionTitle('Cảnh báo bảo mật'),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.alertRed.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${filteredAlerts.length} cảnh báo',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.alertRed),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),

        // Alert filter chips
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _filterChip('Tất cả', 'ALL'),
              _filterChip('Đang mở', 'OPEN'),
              _filterChip('Đã xử lý', 'RESOLVED'),
              _filterChip('Mức cao', 'HIGH'),
              _filterChip('Nghiêm trọng', 'CRITICAL'),
            ],
          ),
        ),
        const SizedBox(height: 8),

        if (filteredAlerts.isEmpty)
          const EmptyStateWidget(
            icon: Icons.verified_user_outlined,
            title: 'Không có cảnh báo phù hợp',
            subtitle: 'Hệ thống an toàn không phát hiện hành vi bất thường.',
          )
        else
          ...filteredAlerts.map((alert) => _AlertCard(alert: alert)),

        const SizedBox(height: 18),

        // ── Security Rules Section ────────────────────────────────────
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const _SectionTitle('Quy tắc phát hiện an toàn'),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.alertRed,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: () => _showCreateRuleSheet(context, ref),
              icon: const Icon(Icons.security_rounded, size: 16),
              label: const Text('Tạo quy tắc mới', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        if (widget.dashboard.rules.isEmpty)
          const EmptyStateWidget(
            icon: Icons.rule_folder_outlined,
            title: 'Không có quy tắc giám sát',
            subtitle: 'Tạo quy tắc giám sát để tự động phát hiện xâm nhập và lạm quyền.',
          )
        else
          ...widget.dashboard.rules.map((rule) => _RuleCard(rule: rule)),
      ],
    );
  }

  Widget _filterChip(String label, String value) {
    final isSelected = _alertFilter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label, style: TextStyle(fontSize: 11.5, fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500)),
        selected: isSelected,
        selectedColor: AppColors.primaryLight.withValues(alpha: 0.2),
        onSelected: (_) => setState(() => _alertFilter = value),
      ),
    );
  }

  Future<void> _showCreateRuleSheet(BuildContext context, WidgetRef ref) async {
    final nameController = TextEditingController();
    final descController = TextEditingController();
    final thresholdController = TextEditingController(text: '5');
    final windowController = TextEditingController(text: '10');
    String selectedType = 'FAILED_LOGIN';
    String selectedAction = 'ALERT';
    bool sendEmail = true;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceMedium,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Tạo quy tắc phát hiện an toàn',
                  style: TextStyle(fontFamily: 'Plus Jakarta Sans', fontWeight: FontWeight.w800, fontSize: 17),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Tên quy tắc *', hintText: 'Ví dụ: Đăng nhập sai liên tiếp'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  dropdownColor: AppColors.surfaceMedium,
                  initialValue: selectedType,
                  items: const [
                    DropdownMenuItem(value: 'FAILED_LOGIN', child: Text('FAILED_LOGIN (Đăng nhập thất bại)')),
                    DropdownMenuItem(value: 'DENIED_CONTENT_ACCESS', child: Text('DENIED_CONTENT_ACCESS (Truy cập bị từ chối)')),
                    DropdownMenuItem(value: 'RATE_LIMIT', child: Text('RATE_LIMIT (Quá tải yêu cầu)')),
                  ],
                  onChanged: (val) {
                    if (val != null) setModalState(() => selectedType = val);
                  },
                  decoration: const InputDecoration(labelText: 'Loại sự kiện giám sát'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: thresholdController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Ngưỡng kích hoạt *'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: windowController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Cửa sổ (Phút) *'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  dropdownColor: AppColors.surfaceMedium,
                  initialValue: selectedAction,
                  items: const [
                    DropdownMenuItem(value: 'ALERT', child: Text('ALERT (Ghi nhận cảnh báo)')),
                    DropdownMenuItem(value: 'BLOCK', child: Text('BLOCK (Khóa / Chặn tự động)')),
                  ],
                  onChanged: (val) {
                    if (val != null) setModalState(() => selectedAction = val);
                  },
                  decoration: const InputDecoration(labelText: 'Hành vi phản ứng'),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Gửi email cảnh báo cho quản trị viên', style: TextStyle(fontSize: 13)),
                  value: sendEmail,
                  activeThumbColor: AppColors.primary,
                  onChanged: (val) => setModalState(() => sendEmail = val),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: descController,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Mô tả chi tiết (Tùy chọn)'),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.alertRed),
                  onPressed: () async {
                    final name = nameController.text.trim();
                    final threshold = int.tryParse(thresholdController.text) ?? 5;
                    final window = int.tryParse(windowController.text) ?? 10;
                    if (name.isEmpty) return;
                    try {
                      await ref.read(adminRepositoryProvider).createRule(
                            name: name,
                            description: descController.text.trim().isEmpty ? null : descController.text.trim(),
                            ruleType: selectedType,
                            threshold: threshold,
                            windowMinutes: window,
                            action: selectedAction,
                            sendAlertEmail: sendEmail,
                          );
                      if (ctx.mounted) Navigator.pop(ctx);
                      ref.invalidate(adminDashboardProvider);
                      if (context.mounted) AppSnackbar.showSuccess(context, 'Đã tạo quy tắc an toàn.');
                    } on AppError catch (e) {
                      if (context.mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
                    }
                  },
                  child: const Text('Tạo quy tắc'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AlertCard extends ConsumerWidget {
  const _AlertCard({required this.alert});
  final SecurityAlertDto alert;

  Color _severityColor(String severity) {
    switch (severity) {
      case 'CRITICAL':
        return AppColors.alertRed;
      case 'HIGH':
        return AppColors.alertRed;
      case 'MEDIUM':
        return AppColors.warningOrange;
      default:
        return AppColors.infoBlue;
    }
  }

  void _showAlertDetails(BuildContext context) {
    final meta = alert.metadata ?? {};
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceMedium,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.shield_outlined, color: AppColors.alertRed, size: 20),
                SizedBox(width: 8),
                Text('Chi tiết cảnh báo an toàn', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              ],
            ),
            const SizedBox(height: 14),
            _KeyValue('Mã cảnh báo', alert.id),
            _KeyValue('Mức độ', alert.severity),
            _KeyValue('Trạng thái', alert.status),
            _KeyValue('Mô tả', alert.description),
            _KeyValue('Thời điểm', DateFormat('dd/MM/yyyy HH:mm:ss').format(alert.createdAt.toLocal())),
            if (alert.actorId != null) _KeyValue('Đối tượng vi phạm', alert.actorId!),
            if (meta['count'] != null) _KeyValue('Số lần đếm', '${meta['count']} / ${meta['threshold'] ?? '—'}'),
            if (meta['rule_type'] != null) _KeyValue('Loại quy tắc', meta['rule_type'].toString()),
            if (meta['action'] != null) _KeyValue('Hành động bị từ chối', meta['action'].toString()),
            if (meta['reason_code'] != null) _KeyValue('Mã lý do', meta['reason_code'].toString()),
            if (meta['correlation_id'] != null) _KeyValue('Mã tương quan', meta['correlation_id'].toString()),
            if (alert.resolvedBy != null) _KeyValue('Xử lý bởi', alert.resolvedBy!),
            if (alert.resolvedAt != null) _KeyValue('Thời điểm xử lý', alert.resolvedAt!),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = _severityColor(alert.severity);

    return _AdminCard(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showAlertDetails(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: color.withValues(alpha: 0.4)),
                  ),
                  child: Text(
                    alert.severity,
                    style: TextStyle(fontFamily: 'Plus Jakarta Sans', fontWeight: FontWeight.w800, fontSize: 11, color: color),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    alert.description,
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.textPrimary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (alert.isOpen)
                  TextButton(
                    onPressed: () => _resolveAlert(context, ref),
                    child: const Text('Xử lý', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                  )
                else
                  const Chip(
                    backgroundColor: AppColors.surfaceLight,
                    label: Text('Đã xử lý', style: TextStyle(fontSize: 10.5, color: AppColors.successGreen, fontWeight: FontWeight.w700)),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              DateFormat('dd/MM/yyyy HH:mm').format(alert.createdAt.toLocal()),
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _resolveAlert(BuildContext context, WidgetRef ref) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;
    try {
      await ref.read(adminRepositoryProvider).resolveAlert(alert.id, user.id);
      ref.invalidate(adminDashboardProvider);
      if (context.mounted) AppSnackbar.showSuccess(context, 'Đã xử lý cảnh báo.');
    } on AppError catch (e) {
      if (context.mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
    }
  }
}

class _RuleCard extends ConsumerWidget {
  const _RuleCard({required this.rule});
  final SecurityRuleDto rule;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rule.name,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: AppColors.textPrimary),
                    ),
                    Text(
                      '${rule.ruleType} · Ngưỡng ${rule.threshold} trong ${rule.windowMinutes}p · ${rule.action}',
                      style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.alertRed, size: 20),
                onPressed: () => _deleteRule(context, ref),
                tooltip: 'Xóa quy tắc',
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // Email alert toggle
              Row(
                children: [
                  Icon(
                    rule.sendAlertEmail ? Icons.email_rounded : Icons.mark_email_unread_outlined,
                    size: 16,
                    color: rule.sendAlertEmail ? AppColors.primary : AppColors.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    rule.sendAlertEmail ? 'Mail cảnh báo: BẬT' : 'Mail cảnh báo: TẮT',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: rule.sendAlertEmail ? AppColors.primary : AppColors.textMuted),
                  ),
                  const SizedBox(width: 4),
                  InkWell(
                    onTap: () => _toggleEmail(context, ref),
                    child: Text(
                      rule.sendAlertEmail ? '(Tắt)' : '(Bật)',
                      style: const TextStyle(fontSize: 11, color: AppColors.infoBlue, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),

              // Enable/Disable switch
              Row(
                children: [
                  Text(rule.enabled ? 'Đang bật' : 'Đã tắt', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  Switch(
                    value: rule.enabled,
                    activeThumbColor: AppColors.successGreen,
                    onChanged: (val) => _toggleRule(context, ref, val),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _toggleRule(BuildContext context, WidgetRef ref, bool enabled) async {
    try {
      await ref.read(adminRepositoryProvider).toggleRule(rule.id, enabled);
      ref.invalidate(adminDashboardProvider);
    } on AppError catch (e) {
      if (context.mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
    }
  }

  Future<void> _toggleEmail(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(adminRepositoryProvider).setRuleEmail(rule.id, !rule.sendAlertEmail);
      ref.invalidate(adminDashboardProvider);
      if (context.mounted) {
        AppSnackbar.showSuccess(context, rule.sendAlertEmail ? 'Đã tắt gửi email cảnh báo.' : 'Đã bật gửi email cảnh báo.');
      }
    } on AppError catch (e) {
      if (context.mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
    }
  }

  Future<void> _deleteRule(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceMedium,
        title: const Text('Xóa quy tắc giám sát?'),
        content: Text('Bạn có chắc chắn muốn xóa quy tắc "${rule.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Hủy')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.alertRed),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Xóa', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        await ref.read(adminRepositoryProvider).deleteRule(rule.id);
        ref.invalidate(adminDashboardProvider);
        if (context.mounted) AppSnackbar.showSuccess(context, 'Đã xóa quy tắc.');
      } on AppError catch (e) {
        if (context.mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
      }
    }
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// 3. INFRASTRUCTURE MONITORING TAB (RabbitMQ, MinIO Object Storage)
// ══════════════════════════════════════════════════════════════════════════════

class _InfraTab extends ConsumerWidget {
  const _InfraTab({required this.dashboard});
  final AdminDashboardDto dashboard;

  String _formatBytes(int? bytes) {
    if (bytes == null || bytes == 0) return '0 B';
    if (bytes >= 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
    if (bytes >= 1024 * 1024) return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    if (bytes >= 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '$bytes B';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final infra = dashboard.infraStatus;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
      children: [

        // ── Infrastructure: RabbitMQ ──────────────────────────────────
        const _SectionTitle('Hàng đợi tin nhắn (RabbitMQ)'),
        if (infra == null)
          const _AdminCard(
            child: Text('Đang tải thông tin hạ tầng...', style: TextStyle(color: AppColors.textMuted)),
          )
        else
          _AdminCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          infra.rabbitmq.ok ? Icons.check_circle_rounded : Icons.error_rounded,
                          color: infra.rabbitmq.ok ? AppColors.successGreen : AppColors.alertRed,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          infra.rabbitmq.node ?? 'RabbitMQ Cluster',
                          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: (infra.rabbitmq.ok ? AppColors.successGreen : AppColors.alertRed).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        infra.rabbitmq.ok ? 'Hoạt động' : 'Lỗi',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: infra.rabbitmq.ok ? AppColors.successGreen : AppColors.alertRed,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _KeyValue('Phiên bản', infra.rabbitmq.version ?? '—'),
                _KeyValue('Số hàng đợi', infra.rabbitmq.queues.length.toString()),
                if (infra.rabbitmq.queues.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  const Text('Chi tiết hàng đợi:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
                  const SizedBox(height: 4),
                  ...infra.rabbitmq.queues.map(
                    (q) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Expanded(child: Text(q.name, style: const TextStyle(fontSize: 11, fontFamily: 'monospace'))),
                          Text('${q.messages} msgs · ${q.consumers} cons', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: 14),

        // ── Infrastructure: MinIO Object Storage ──────────────────────
        const _SectionTitle('Lưu trữ đối tượng (MinIO Storage)'),
        if (infra != null)
          _AdminCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          infra.minio.ok ? Icons.check_circle_rounded : Icons.error_rounded,
                          color: infra.minio.ok ? AppColors.successGreen : AppColors.alertRed,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        const Text('MinIO Object Storage', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: (infra.minio.ok ? AppColors.successGreen : AppColors.alertRed).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        infra.minio.ok ? 'Hoạt động' : 'Lỗi',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: infra.minio.ok ? AppColors.successGreen : AppColors.alertRed,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _KeyValue('Tổng dung lượng', _formatBytes(infra.minio.totalBytes)),
                _KeyValue('Tổng đối tượng', (infra.minio.totalObjects ?? 0).toString()),
                _KeyValue('Số Buckets', infra.minio.buckets.length.toString()),
                if (infra.minio.buckets.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  const Text('Danh sách Bucket:', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
                  const SizedBox(height: 4),
                  ...infra.minio.buckets.map(
                    (b) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Expanded(child: Text(b.name, style: const TextStyle(fontSize: 11, fontFamily: 'monospace'))),
                          Text('${b.objects} objs · ${_formatBytes(b.bytes)}', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// 4. AUDIT TAB (Chain Verification & Filtered Hash Chain Events)
// ══════════════════════════════════════════════════════════════════════════════

class _AuditTab extends ConsumerStatefulWidget {
  const _AuditTab({required this.dashboard});
  final AdminDashboardDto dashboard;

  @override
  ConsumerState<_AuditTab> createState() => _AuditTabState();
}

class _AuditTabState extends ConsumerState<_AuditTab> {
  String _domainFilter = 'ALL';

  @override
  Widget build(BuildContext context) {
    final head = widget.dashboard.chainHead;

    var events = widget.dashboard.auditEvents;
    if (_domainFilter != 'ALL') {
      events = events.where((e) => e.eventType.split('.').first == _domainFilter || e.resourceType.toLowerCase().contains(_domainFilter)).toList();
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
      children: [
        _AdminCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Đầu chuỗi kiểm toán (Audit Hash Chain Head)',
                style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.textPrimary),
              ),
              const SizedBox(height: 10),
              _KeyValue('Sequence', head.sequence.toString()),
              _KeyValue('Sự kiện cuối', _short(head.lastEventId)),
              _KeyValue('Mã băm cuối', _hash(head.lastHash)),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () async {
                  try {
                    final result = await ref.read(adminRepositoryProvider).verifyChain();
                    if (context.mounted) {
                      AppSnackbar.showSuccess(
                        context,
                        result.valid ? 'Chuỗi kiểm toán hợp lệ toàn vẹn 100%' : 'Chuỗi kiểm toán bị đứt gãy tại vị trí #${result.brokenAt}',
                      );
                    }
                  } on AppError catch (e) {
                    if (context.mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
                  }
                },
                icon: const Icon(Icons.verified_rounded, size: 18),
                label: const Text('Xác minh tính toàn vẹn chuỗi Hash'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const _SectionTitle('Lịch sử kiểm toán'),
            Text('${events.length} sự kiện', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
          ],
        ),

        // Domain filter chips
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _filterChip('Tất cả', 'ALL'),
              _filterChip('Xác thực', 'auth'),
              _filterChip('Người dùng', 'user'),
              _filterChip('Phân quyền', 'permission'),
              _filterChip('An toàn', 'security'),
              _filterChip('Công việc', 'task'),
              _filterChip('Tài liệu', 'document'),
            ],
          ),
        ),
        const SizedBox(height: 8),

        if (events.isEmpty)
          const EmptyStateWidget(
            icon: Icons.receipt_long_outlined,
            title: 'Không có sự kiện kiểm toán',
            subtitle: 'Sự kiện kiểm toán sẽ xuất hiện ở đây khi các hành động được ghi nhận.',
          )
        else
          ...events.map(
            (event) => _AdminCard(
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _showAuditEventDetail(context, event),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.infoBlue.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '#${event.sequenceNumber}',
                        style: const TextStyle(color: AppColors.infoBlue, fontWeight: FontWeight.w800, fontSize: 11),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            event.eventType,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: AppColors.textPrimary),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Tài nguyên: ${event.resourceType} · ${_short(event.resourceId)}',
                            style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                          ),
                          Text(
                            DateFormat('dd/MM/yyyy HH:mm:ss').format(event.occurredAt.toLocal()),
                            style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _filterChip(String label, String value) {
    final isSelected = _domainFilter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label, style: TextStyle(fontSize: 11.5, fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500)),
        selected: isSelected,
        selectedColor: AppColors.primaryLight.withValues(alpha: 0.2),
        onSelected: (_) => setState(() => _domainFilter = value),
      ),
    );
  }

  void _showAuditEventDetail(BuildContext context, AuditEventDto event) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surfaceMedium,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.receipt_long_rounded, color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Text('Sự kiện kiểm toán #${event.sequenceNumber}', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              ],
            ),
            const SizedBox(height: 14),
            _KeyValue('Loại sự kiện', event.eventType),
            _KeyValue('Thời điểm', DateFormat('dd/MM/yyyy HH:mm:ss').format(event.occurredAt.toLocal())),
            _KeyValue('Loại tài nguyên', event.resourceType),
            _KeyValue('Mã tài nguyên', event.resourceId),
            if (event.actorId != null) _KeyValue('Mã người thao tác', event.actorId!),
            _KeyValue('Mã băm (Hash)', event.currentHash),
            if (event.payload != null && event.payload!.isNotEmpty) ...[
              const SizedBox(height: 8),
              const Text('Payload chi tiết:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
              const SizedBox(height: 4),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: AppColors.surfaceLight, borderRadius: BorderRadius.circular(8)),
                child: Text(
                  event.payload.toString(),
                  style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// SHARED ADMIN UTILITY WIDGETS
// ══════════════════════════════════════════════════════════════════════════════

class _AdminCard extends StatelessWidget {
  const _AdminCard({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceMedium,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.glassBorder),
        boxShadow: AppShadows.cardLight,
      ),
      child: child,
    );
  }
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.metrics});
  final List<_Metric> metrics;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 2.2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: metrics.map((m) => _MetricTile(metric: m)).toList(),
    );
  }
}

class _Metric {
  const _Metric(this.label, this.value, this.icon, this.color);
  final String label;
  final String value;
  final IconData icon;
  final Color color;
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({required this.metric});
  final _Metric metric;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceMedium,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: metric.color.withValues(alpha: 0.3)),
        boxShadow: AppShadows.cardLight,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: metric.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(metric.icon, color: metric.color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  metric.value,
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: metric.color,
                  ),
                ),
                Text(
                  metric.label,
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
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontFamily: 'Plus Jakarta Sans',
          fontWeight: FontWeight.w800,
          fontSize: 15,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }
}

class _KeyValue extends StatelessWidget {
  const _KeyValue(this.keyLabel, this.value);
  final String keyLabel;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              keyLabel,
              style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted, fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

String _short(String? text) {
  if (text == null || text.isEmpty) return '—';
  if (text.length <= 12) return text;
  return '${text.substring(0, 6)}...${text.substring(text.length - 4)}';
}

String _hash(String? text) {
  if (text == null || text.isEmpty) return '—';
  if (text.length <= 16) return text;
  return '${text.substring(0, 8)}...${text.substring(text.length - 6)}';
}
