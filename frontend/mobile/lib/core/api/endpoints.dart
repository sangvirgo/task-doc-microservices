// lib/core/api/endpoints.dart

/// All public API Gateway endpoint paths.
/// Never call service ports 3001–3009 directly.
/// Never call /internal/* endpoints.
class Endpoints {
  Endpoints._();

  // ── Authentication ──────────────────────────────────────────────────────────
  static const String register = '/api/auth/register';
  static const String adminRegister = '/api/auth/admin/register';
  static const String verifyEmail = '/api/auth/verify-email';
  static const String resendOtp = '/api/auth/resend-otp';
  static const String login = '/api/auth/login';
  static const String refresh = '/api/auth/refresh';
  static const String logout = '/api/auth/logout';

  // ── Statistics (API Gateway Aggregator) ─────────────────────────────────────
  static const String statisticsOverview = '/api/statistics/overview';

  // ── Users ───────────────────────────────────────────────────────────────────
  static const String users = '/api/users';
  static const String userDirectory = '/api/users/directory';
  static String userById(String id) => '/api/users/$id';
  static String lockUser(String id) => '/api/users/$id/lock';
  static String unlockUser(String id) => '/api/users/$id/unlock';
  static String grantCapability(String id) => '/api/users/$id/capabilities';
  static String revokeCapability(String id, String capability) =>
      '/api/users/$id/capabilities/$capability';

  // ── Tasks ───────────────────────────────────────────────────────────────────
  static const String tasks = '/api/tasks';
  static String taskById(String id) => '/api/tasks/$id';
  static String taskStatus(String id) => '/api/tasks/$id/status';
  static String taskAssign(String id) => '/api/tasks/$id/assign';
  static String taskBlock(String id) => '/api/tasks/$id/block';
  static String taskUnblock(String id) => '/api/tasks/$id/unblock';
  static String taskParticipants(String id) => '/api/tasks/$id/participants';
  static String taskComments(String id) => '/api/tasks/$id/comments';
  static String taskSubmit(String id) => '/api/tasks/$id/submit';
  static String taskReview(String submissionId) =>
      '/api/tasks/submissions/$submissionId/review';
  static String taskReviewer(String id) => '/api/tasks/$id/reviewer';
  static String taskActivity(String id) => '/api/tasks/$id/activity';
  static String taskSubmissions(String id) => '/api/tasks/$id/submissions';
  static String taskSubmissionById(String id, String submissionId) =>
      '/api/tasks/$id/submissions/$submissionId';
  static String taskSubmissionReview(String id, String submissionId) =>
      '/api/tasks/$id/submissions/$submissionId/review';

  // ── Documents ───────────────────────────────────────────────────────────────
  static const String documents = '/api/documents';
  static const String documentUpload = '/api/documents/upload';
  static String documentById(String id) => '/api/documents/$id';
  static String documentPreview(String id) => '/api/documents/$id/preview';
  static String documentPreviewSession(String id, int version) =>
      '/api/documents/$id/versions/$version/preview-session';
  static String documentPreviewPage(String id, int version, String sessionId, int page) =>
      '/api/documents/$id/versions/$version/preview-session/$sessionId/pages/$page';
  static String documentRevokePreviewSession(String id, int version, String sessionId) =>
      '/api/documents/$id/versions/$version/preview-session/$sessionId/revoke';
  static String documentVersions(String id) => '/api/documents/$id/versions';
  static String documentVersion(String id, int version) =>
      '/api/documents/$id/versions/$version';
  static String documentDownloadTicket(String id) =>
      '/api/documents/$id/download-ticket';
  static String documentDownload(String id) => '/api/documents/$id/download';
  static String documentRedeem(String id, int version) =>
      '/api/documents/$id/versions/$version/redeem';

  // ── Task Documents ──────────────────────────────────────────────────────────
  static String taskDocuments(String taskId) => '/api/tasks/$taskId/documents';
  static String taskDocumentGrants(String taskId, String documentId) =>
      '/api/tasks/$taskId/documents/$documentId/grants';

  // ── Permission Grants ───────────────────────────────────────────────────────
  static const String grants = '/api/permissions/grants';
  static String grantById(String id) => '/api/permissions/grants/$id';
  static String grantDelegate(String id) =>
      '/api/permissions/grants/$id/delegate';

  // ── Notifications ───────────────────────────────────────────────────────────
  static const String notifications = '/api/notifications';
  static String notificationById(String id) => '/api/notifications/$id';
  static String markNotificationRead(String id) =>
      '/api/notifications/$id/read';
  static const String markAllNotificationsRead = '/api/notifications/read-all';
  static String notificationPreferences(String userId) =>
      '/api/notifications/preferences/$userId';

  // ── Security Alerts & Rules ────────────────────────────────────────────────
  static const String alerts = '/api/monitoring/alerts';
  static String alertById(String id) => '/api/monitoring/alerts/$id';
  static String resolveAlert(String id) =>
      '/api/monitoring/alerts/$id/resolve';
  static const String monitoringRules = '/api/monitoring/rules';
  static String toggleMonitoringRule(String id) =>
      '/api/monitoring/rules/$id/toggle';
  static String setMonitoringRuleEmail(String id) =>
      '/api/monitoring/rules/$id/email';
  static String deleteMonitoringRule(String id) =>
      '/api/monitoring/rules/$id';

  // ── Infrastructure & System Monitoring (Admin) ─────────────────────────────
  static const String infraStatus = '/api/infra/status';

  // ── Records ─────────────────────────────────────────────────────────────────
  static const String records = '/api/records';
  static String recordById(String id) => '/api/records/$id';
  static String recordEntries(String id) => '/api/records/$id/entries';
  static String sealRecord(String id) => '/api/records/$id/seal';

  // ── Transfer Packages ───────────────────────────────────────────────────────
  static const String transferPackages = '/api/transfer-packages';
  static String transferPackageById(String id) => '/api/transfer-packages/$id';
  static String submitPackage(String id) =>
      '/api/transfer-packages/$id/submit';
  static String receivePackage(String id) =>
      '/api/transfer-packages/$id/receive';
  static String acceptPackage(String id) =>
      '/api/transfer-packages/$id/accept';
  static String rejectPackage(String id) =>
      '/api/transfer-packages/$id/reject';
  static String archivePackage(String id) =>
      '/api/transfer-packages/$id/archive';

  // ── Retention & Disposal ────────────────────────────────────────────────────
  static const String checkEligibility =
      '/api/retention-disposal/check-eligibility';
  static const String approveDisposal =
      '/api/retention-disposal/approve-disposal';
  static const String executeDisposal =
      '/api/retention-disposal/execute-disposal';
  static const String holds = '/api/retention-disposal/holds';
  static String releaseHold(String id) =>
      '/api/retention-disposal/holds/$id/release';
  static const String disposalApprovals =
      '/api/retention-disposal/approvals';

  // ── Audit ───────────────────────────────────────────────────────────────────
  static const String auditEvents = '/api/audit/events';
  static String auditEventById(String id) => '/api/audit/events/$id';
  static const String auditChainHead = '/api/audit/chain/head';
  static const String auditChainVerify = '/api/audit/chain/verify';
}

