// lib/features/profile/profile_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_provider.dart';
import '../../core/config/app_config.dart';
import '../../core/errors/app_error.dart';
import '../../core/models/notification_model.dart';
import '../../core/models/user_model.dart';
import '../../shared/app_theme.dart';
import '../../shared/widgets/app_snackbar.dart';
import '../../shared/widgets/decorative_patterns.dart';
import '../../features/auth/auth_repository.dart';
import '../../features/notifications/notifications_repository.dart';

final _notificationPrefsProvider =
    FutureProvider.family<NotificationPreferenceDto, String>(
  (ref, userId) =>
      ref.read(notificationsRepositoryProvider).getPreferences(userId),
);

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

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
                  color: AppColors.accent,
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hồ sơ cá nhân',
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontWeight: FontWeight.w800,
                    fontSize: 17.5,
                    color: AppColors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
                Text(
                  'Danh tính & Phiên làm việc',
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
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(0.8),
          child: Divider(height: 0.8, color: AppColors.divider),
        ),
      ),
      body: DotGridBackground(
        child: user == null
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.accent))
            : ListView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                children: [
                  // ── Hero Profile ID Card ─────────────────────────────────
                  _buildProfileHero(user),

                  const SizedBox(height: 24),

                  // ── Status warning if locked ─────────────────────────────
                  if (user.isLocked)
                    Container(
                      padding: const EdgeInsets.all(16),
                      margin: const EdgeInsets.only(bottom: 20),
                      decoration: BoxDecoration(
                        color: AppColors.alertRed.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: AppColors.alertRed.withValues(alpha: 0.4),
                            width: 1),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.lock_rounded,
                              color: AppColors.alertRed, size: 20),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Tài khoản của bạn đã bị khóa. Vui lòng liên hệ quản trị viên.',
                              style: TextStyle(
                                fontFamily: 'Plus Jakarta Sans',
                                color: AppColors.alertRed,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ).animate().fadeIn(delay: 200.ms),

                  // ── Account Credentials Section ──────────────────────────
                  _Section(
                    title: 'Danh tính Không gian',
                    children: [
                      _InfoTile(
                        icon: Icons.fingerprint_rounded,
                        iconColor: AppColors.slackCyan,
                        label: 'Mã thành viên',
                        value: user.id.length > 12
                            ? '${user.id.substring(0, 10)}…'
                            : user.id,
                      ),
                      if (user.capabilities.isNotEmpty)
                        _InfoTile(
                          icon: Icons.verified_user_rounded,
                          iconColor: AppColors.slackGreen,
                          label: 'Quyền hạn',
                          value: user.capabilities.join(', '),
                        ),
                    ],
                  ).animate().fadeIn(delay: 250.ms),

                  const SizedBox(height: 16),

                  // ── Extra Workspaces & Utilities (For Employees) ─────────
                  if (user.isEmployee) ...[
                    _Section(
                      title: 'Tiện ích mở rộng',
                      children: [
                        _NavTile(
                          icon: Icons.inventory_2_outlined,
                          iconColor: AppColors.slackGreen,
                          label: 'Kho lưu trữ & Gói chuyển giao',
                          subtitle: 'Quản lý hồ sơ niêm phong và gói lưu trữ',
                          onTap: () => context.push('/records'),
                        ),
                        _NavTile(
                          icon: Icons.notifications_none_rounded,
                          iconColor: AppColors.slackPink,
                          label: 'Thông báo hệ thống',
                          subtitle: 'Xem toàn bộ thông báo gửi đến bạn',
                          onTap: () => context.push('/notifications'),
                        ),
                      ],
                    ).animate().fadeIn(delay: 280.ms),
                    const SizedBox(height: 16),
                  ],

                  // ── Notification Preferences Section ──────────────────────
                  _NotificationPrefsSection(userId: user.id)
                      .animate()
                      .fadeIn(delay: 320.ms),

                  const SizedBox(height: 28),

                  // ── Cluster & Environment Section ────────────────────────
                  _Section(
                    title: 'Cụm & Viễn đo (Cluster & Telemetry)',
                    children: [
                      const _InfoTile(
                        icon: Icons.layers_rounded,
                        iconColor: AppColors.primaryBright,
                        label: 'Kiến trúc máy khách',
                        value: 'C17 Work OS Mobile v1.0.0',
                      ),
                      _InfoTile(
                        icon: Icons.hub_rounded,
                        iconColor: AppColors.accent,
                        label: 'Điểm cuối API Gateway',
                        value: AppConfig.baseUrl,
                      ),
                    ],
                  ).animate().fadeIn(delay: 300.ms),

                  const SizedBox(height: 28),

                  // ── Logout Action Button ─────────────────────────────────
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.alertRed.withValues(alpha: 0.15),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final confirmed = await _confirmLogout(context);
                        if (confirmed == true) {
                          try {
                            final repo = ref.read(authRepositoryProvider);
                            await repo.logout();
                            await ref.read(authProvider.notifier).logout();
                          } on AppError catch (e) {
                            if (context.mounted) {
                              AppSnackbar.showError(
                                  context, errorDisplayMessage(e));
                            }
                          }
                        }
                      },
                      icon: const Icon(Icons.logout_rounded,
                          size: 18, color: AppColors.alertRed),
                      label: const Text(
                        'Đăng xuất khỏi Không gian',
                        style: TextStyle(
                          fontFamily: 'Plus Jakarta Sans',
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                          color: AppColors.alertRed,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        backgroundColor:
                            AppColors.alertRed.withValues(alpha: 0.08),
                        side: BorderSide(
                          color: AppColors.alertRed.withValues(alpha: 0.4),
                          width: 1,
                        ),
                        minimumSize: const Size(double.infinity, 50),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ).animate().fadeIn(delay: 350.ms),

                  const SizedBox(height: 60),
                ],
              ),
      ),
    );
  }

  Widget _buildProfileHero(UserDto user) {
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      borderRadius: 20,
      child: Column(
        children: [
          // Glowing Avatar with Live Status Beacon
          Stack(
            alignment: Alignment.bottomRight,
            children: [
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  gradient: AppGradients.primaryButton,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.glassBorderAccent,
                    width: 2,
                  ),
                  boxShadow: AppShadows.primaryGlow,
                ),
                child: Center(
                  child: Text(
                    user.initials,
                    style: const TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontWeight: FontWeight.w800,
                      fontSize: 32,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 2,
                right: 2,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: AppColors.surfaceDark,
                    shape: BoxShape.circle,
                  ),
                  child: const PulsingStatusDot(
                    color: AppColors.onlineGreen,
                    size: 10,
                  ),
                ),
              ),
            ],
          )
              .animate()
              .scale(
                begin: const Offset(0.85, 0.85),
                end: const Offset(1, 1),
                duration: 400.ms,
                curve: Curves.easeOutCubic,
              ),

          const SizedBox(height: 16),

          Text(
            user.displayName,
            style: const TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontWeight: FontWeight.w800,
              fontSize: 21,
              color: AppColors.textPrimary,
              letterSpacing: -0.3,
            ),
          ),

          const SizedBox(height: 4),

          Text(
            user.email,
            style: const TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),

          const SizedBox(height: 12),

          // Role Badge
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              gradient: user.isAdmin
                  ? AppGradients.accentButton
                  : const LinearGradient(
                      colors: [Color(0xFF0284C7), Color(0xFF0369A1)],
                    ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: user.isAdmin ? AppShadows.accentGlow : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  user.isAdmin
                      ? Icons.admin_panel_settings_rounded
                      : Icons.verified_user_rounded,
                  size: 15,
                  color: user.isAdmin
                      ? AppColors.surfaceDarkest
                      : Colors.white,
                ),
                const SizedBox(width: 6),
                Text(
                  user.role,
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: user.isAdmin
                        ? AppColors.surfaceDarkest
                        : Colors.white,
                    letterSpacing: 0.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<bool?> _confirmLogout(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceMedium,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: AppColors.alertRed, size: 22),
            SizedBox(width: 10),
            Text(
              'Đăng xuất',
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        content: const Text(
          'Bạn có chắc chắn muốn đăng xuất khỏi không gian làm việc C17 không?',
          style: TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            color: AppColors.textSecondary,
            fontSize: 14,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              'Hủy',
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.alertRed,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              minimumSize: const Size(100, 40),
            ),
            child: const Text(
              'Đăng xuất',
              style: TextStyle(
                fontFamily: 'Plus Jakarta Sans',
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Helper Widgets ─────────────────────────────────────────────────────────

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title.toUpperCase(),
            style: const TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: AppColors.textSecondary,
              letterSpacing: 0.8,
            ),
          ),
        ),
        GlassCard(
          padding: EdgeInsets.zero,
          borderRadius: 16,
          borderColor: AppColors.border,
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: iconColor.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontFamily: 'Plus Jakarta Sans',
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontFamily: 'Plus Jakarta Sans',
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: iconColor.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Icon(icon, size: 18, color: iconColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13.5,
                      fontFamily: 'Plus Jakarta Sans',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11.5,
                      fontFamily: 'Plus Jakarta Sans',
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded,
                size: 14, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

// ── Notification Preferences Section ──────────────────────────────────────


class _NotificationPrefsSection extends ConsumerStatefulWidget {
  const _NotificationPrefsSection({required this.userId});
  final String userId;

  @override
  ConsumerState<_NotificationPrefsSection> createState() =>
      _NotificationPrefsSectionState();
}

class _NotificationPrefsSectionState
    extends ConsumerState<_NotificationPrefsSection> {
  bool? _emailEnabled;
  bool? _inAppEnabled;
  bool _isSaving = false;

  Future<void> _toggle({bool? email, bool? inApp}) async {
    setState(() => _isSaving = true);
    try {
      final repo = ref.read(notificationsRepositoryProvider);
      await repo.updatePreferences(
        widget.userId,
        emailEnabled: email,
        inAppEnabled: inApp,
      );
      ref.invalidate(_notificationPrefsProvider(widget.userId));
      if (email != null) setState(() => _emailEnabled = email);
      if (inApp != null) setState(() => _inAppEnabled = inApp);
    } on AppError catch (e) {
      if (mounted) AppSnackbar.showError(context, errorDisplayMessage(e));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefsAsync =
        ref.watch(_notificationPrefsProvider(widget.userId));

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.notifications_rounded,
                    size: 16, color: AppColors.accent),
              ),
              const SizedBox(width: 10),
              const Text(
                'Cài đặt thông báo',
                style: TextStyle(
                  fontFamily: 'Plus Jakarta Sans',
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          prefsAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(
                  height: 20,
                  width: 20,
                  child:
                      CircularProgressIndicator(color: AppColors.accent, strokeWidth: 2),
                ),
              ),
            ),
            error: (_, __) => const Text(
              'Không thể tải cài đặt thông báo.',
              style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                  fontFamily: 'Plus Jakarta Sans'),
            ),
            data: (prefs) {
              final emailOn = _emailEnabled ?? prefs.emailEnabled;
              final inAppOn = _inAppEnabled ?? prefs.inAppEnabled;
              return Column(
                children: [
                  _PrefToggle(
                    icon: Icons.email_outlined,
                    label: 'Thông báo Email',
                    subtitle: 'Nhận các bản cập nhật qua email',
                    value: emailOn,
                    onChanged: _isSaving
                        ? null
                        : (v) => _toggle(email: v),
                  ),
                  const Divider(
                      color: AppColors.divider, height: 1, thickness: 0.5),
                  _PrefToggle(
                    icon: Icons.notifications_outlined,
                    label: 'Thông báo trong ứng dụng',
                    subtitle: 'Hiển thị cảnh báo bên trong ứng dụng',
                    value: inAppOn,
                    onChanged: _isSaving
                        ? null
                        : (v) => _toggle(inApp: v),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PrefToggle extends StatelessWidget {
  const _PrefToggle({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 11.5,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppColors.accent,
            activeTrackColor: AppColors.accent.withValues(alpha: 0.3),
            inactiveTrackColor: AppColors.surfaceLight,
            inactiveThumbColor: AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}
