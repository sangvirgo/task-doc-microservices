// lib/shared/widgets/main_scaffold.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../app_theme.dart';
import '../../core/auth/auth_provider.dart';
import '../../core/routing/app_router.dart';

/// Shell scaffold with premium gradient-accent floating bottom navigation bar.
class MainScaffold extends ConsumerWidget {
  const MainScaffold({
    super.key,
    required this.child,
    required this.location,
  });

  final Widget child;
  final String location;

  int _employeeIndex(String location) {
    if (location.startsWith('/documents')) return 1;
    if (location.startsWith('/grants')) return 2;
    if (location.startsWith('/audit')) return 3;
    if (location.startsWith('/profile')) return 4;
    return 0; // tasks
  }

  int _adminIndex(String location) {
    if (location.startsWith('/admin')) return 0;
    if (location.startsWith('/profile')) return 1;
    return 0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final isAdmin = user?.isAdmin ?? false;
    final currentIndex =
        isAdmin ? _adminIndex(location) : _employeeIndex(location);
    return Scaffold(
      backgroundColor: AppColors.surfaceDarkest,
      body: child,
      bottomNavigationBar: isAdmin
          ? _AdminBottomNav(
              currentIndex: currentIndex,
              onTap: (index) {
                switch (index) {
                  case 0:
                    context.go(AppRoutes.admin);
                  case 1:
                    context.go(AppRoutes.profile);
                }
              },
            )
          : _C17BottomNav(
              currentIndex: currentIndex,
              onTap: (index) {
                switch (index) {
                  case 0:
                    context.go(AppRoutes.tasks);
                  case 1:
                    context.go(AppRoutes.documents);
                  case 2:
                    context.go(AppRoutes.grants);
                  case 3:
                    context.go(AppRoutes.audit);
                  case 4:
                    context.go(AppRoutes.profile);
                }
              },
            ),
    );
  }
}

class _AdminBottomNav extends StatelessWidget {
  const _AdminBottomNav({
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return _NavBarShell(
      children: [
        _NavItem(
          icon: Icons.admin_panel_settings_outlined,
          activeIcon: Icons.admin_panel_settings_rounded,
          label: 'Quản trị',
          isActive: currentIndex == 0,
          activeColor: AppColors.primary,
          onTap: () => onTap(0),
        ),
        _NavItem(
          icon: Icons.person_outline_rounded,
          activeIcon: Icons.person_rounded,
          label: 'Cá nhân',
          isActive: currentIndex == 1,
          activeColor: AppColors.slackCyan,
          onTap: () => onTap(1),
        ),
      ],
    );
  }
}

class _C17BottomNav extends StatelessWidget {
  const _C17BottomNav({
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return _NavBarShell(
      children: [
        _NavItem(
          icon: Icons.task_alt_outlined,
          activeIcon: Icons.task_alt_rounded,
          label: 'Nhiệm vụ',
          isActive: currentIndex == 0,
          activeColor: AppColors.primary,
          onTap: () => onTap(0),
        ),
        _NavItem(
          icon: Icons.folder_open_outlined,
          activeIcon: Icons.folder_rounded,
          label: 'Tài liệu',
          isActive: currentIndex == 1,
          activeColor: AppColors.slackCyan,
          onTap: () => onTap(1),
        ),
        _NavItem(
          icon: Icons.vpn_key_outlined,
          activeIcon: Icons.vpn_key_rounded,
          label: 'Phân quyền',
          isActive: currentIndex == 2,
          activeColor: AppColors.accentDeep,
          onTap: () => onTap(2),
        ),
        _NavItem(
          icon: Icons.receipt_long_outlined,
          activeIcon: Icons.receipt_long_rounded,
          label: 'Nhật ký',
          isActive: currentIndex == 3,
          activeColor: AppColors.slackPink,
          onTap: () => onTap(3),
        ),
        _NavItem(
          icon: Icons.person_outline_rounded,
          activeIcon: Icons.person_rounded,
          label: 'Cá nhân',
          isActive: currentIndex == 4,
          activeColor: AppColors.slackGreen,
          onTap: () => onTap(4),
        ),
      ],
    );
  }
}

/// Shared bottom nav shell with gradient rainbow top border.
class _NavBarShell extends StatelessWidget {
  const _NavBarShell({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        boxShadow: AppShadows.navbarShadow,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Rainbow gradient top accent line ────────────────────────────
          Container(
            height: 3,
            decoration: const BoxDecoration(
              gradient: AppGradients.navbarTop,
            ),
          ),
          SafeArea(
            top: false,
            child: SizedBox(
              height: 68,
              child: Row(children: children),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.activeColor,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          splashColor: activeColor.withValues(alpha: 0.10),
          highlightColor: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  padding: EdgeInsets.symmetric(
                    horizontal: isActive ? 18 : 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    gradient: isActive
                        ? LinearGradient(
                            colors: [
                              activeColor.withValues(alpha: 0.18),
                              activeColor.withValues(alpha: 0.08),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : null,
                    borderRadius: BorderRadius.circular(22),
                    border: isActive
                        ? Border.all(
                            color: activeColor.withValues(alpha: 0.30),
                            width: 1,
                          )
                        : null,
                    boxShadow: isActive
                        ? [
                            BoxShadow(
                              color: activeColor.withValues(alpha: 0.20),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Icon(
                    isActive ? activeIcon : icon,
                    color: isActive ? activeColor : AppColors.textMuted,
                    size: 25,
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 200),
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 11.5,
                    fontWeight:
                        isActive ? FontWeight.w800 : FontWeight.w500,
                    color: isActive ? activeColor : AppColors.textMuted,
                    letterSpacing: isActive ? 0.3 : 0.1,
                  ),
                  child: Text(label),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
