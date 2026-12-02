// lib/core/routing/app_router.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../auth/auth_provider.dart';
import '../../features/auth/login_screen.dart';
import '../../features/admin/admin_dashboard_screen.dart';
import '../../features/tasks/task_list_screen.dart';
import '../../features/tasks/task_detail_screen.dart';
import '../../features/documents/document_list_screen.dart';
import '../../features/documents/document_detail_screen.dart';
import '../../features/documents/upload_document_screen.dart';
import '../../features/grants/grant_list_screen.dart';
import '../../features/grants/grant_detail_screen.dart';
import '../../features/audit/activity_log_screen.dart';
import '../../features/notifications/notification_list_screen.dart';
import '../../features/records/record_list_screen.dart';
import '../../features/records/record_detail_screen.dart';
import '../../features/records/transfer_package_detail_screen.dart';
import '../../features/records/retention_disposal_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../shared/widgets/main_scaffold.dart';

/// Route path constants.
class AppRoutes {
  AppRoutes._();

  static const String login = '/login';
  static const String admin = '/admin';
  static const String tasks = '/tasks';
  static const String taskDetail = '/tasks/:id';
  static const String documents = '/documents';
  static const String documentDetail = '/documents/:id';
  static const String uploadDocument = '/documents/upload';
  static const String grants = '/grants';
  static const String grantDetail = '/grants/:id';
  static const String audit = '/audit';
  static const String notifications = '/notifications';
  static const String records = '/records';
  static const String recordDetail = '/records/:id';
  static const String transferPackageDetail = '/transfer-packages/:id';
  static const String retentionDisposal = '/retention-disposal';
  static const String profile = '/profile';
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authProvider);

  return GoRouter(
    initialLocation: AppRoutes.tasks,
    redirect: (context, state) {
      final isLoading = authState.isLoading;
      if (isLoading) return null;

      final isAuthenticated =
          authState.valueOrNull is AuthAuthenticated;
      final isOnLoginPage = state.matchedLocation == AppRoutes.login;

      if (!isAuthenticated && !isOnLoginPage) {
        return AppRoutes.login;
      }
      if (isAuthenticated && isOnLoginPage) {
        final user = (authState.valueOrNull as AuthAuthenticated).user;
        return user.isAdmin ? AppRoutes.admin : AppRoutes.tasks;
      }
      if (isAuthenticated) {
        final user = (authState.valueOrNull as AuthAuthenticated).user;
        final isAdminRoute = state.matchedLocation.startsWith(AppRoutes.admin);
        if (user.isAdmin && !isAdminRoute && state.matchedLocation != AppRoutes.profile) {
          return AppRoutes.admin;
        }
        if (!user.isAdmin && isAdminRoute) {
          return AppRoutes.tasks;
        }
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            MainScaffold(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(
            path: AppRoutes.admin,
            builder: (context, state) => const AdminDashboardScreen(),
          ),
          GoRoute(
            path: AppRoutes.tasks,
            builder: (context, state) => const TaskListScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) => TaskDetailScreen(
                  taskId: state.pathParameters['id']!,
                ),
              ),
            ],
          ),
          GoRoute(
            path: AppRoutes.documents,
            builder: (context, state) => const DocumentListScreen(),
            routes: [
              GoRoute(
                path: 'upload',
                builder: (context, state) => const UploadDocumentScreen(),
              ),
              GoRoute(
                path: ':id',
                builder: (context, state) => DocumentDetailScreen(
                  documentId: state.pathParameters['id']!,
                  taskId: state.uri.queryParameters['taskId'] ??
                      state.uri.queryParameters['task_id'],
                ),
              ),
            ],
          ),
          GoRoute(
            path: AppRoutes.grants,
            builder: (context, state) => const GrantListScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) => GrantDetailScreen(
                  grantId: state.pathParameters['id']!,
                ),
              ),
            ],
          ),
          GoRoute(
            path: AppRoutes.audit,
            builder: (context, state) => const ActivityLogScreen(),
          ),
          GoRoute(
            path: AppRoutes.notifications,
            builder: (context, state) => const NotificationListScreen(),
          ),
          GoRoute(
            path: AppRoutes.records,
            builder: (context, state) => const RecordListScreen(),
            routes: [
              GoRoute(
                path: ':id',
                builder: (context, state) => RecordDetailScreen(
                  recordId: state.pathParameters['id']!,
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/transfer-packages/:id',
            builder: (context, state) => TransferPackageDetailScreen(
              packageId: state.pathParameters['id']!,
            ),
          ),
          GoRoute(
            path: AppRoutes.retentionDisposal,
            builder: (context, state) => const RetentionDisposalScreen(),
          ),
          GoRoute(
            path: AppRoutes.profile,
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text('Không tìm thấy trang: ${state.error}'),
      ),
    ),
  );
});
