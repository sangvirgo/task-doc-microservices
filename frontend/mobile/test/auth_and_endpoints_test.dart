// test/auth_and_endpoints_test.dart

import 'package:flutter_test/flutter_test.dart';
import 'package:c17_mobile/core/api/endpoints.dart';
import 'package:c17_mobile/core/models/auth_models.dart';
import 'package:c17_mobile/core/models/statistics_model.dart';
import 'package:c17_mobile/core/models/task_model.dart';
import 'package:c17_mobile/core/models/user_model.dart';
import 'package:c17_mobile/features/admin/admin_models.dart';

void main() {
  group('Endpoints Consistency Tests', () {
    test('Authentication endpoints match backend', () {
      expect(Endpoints.register, equals('/api/auth/register'));
      expect(Endpoints.adminRegister, equals('/api/auth/admin/register'));
      expect(Endpoints.verifyEmail, equals('/api/auth/verify-email'));
      expect(Endpoints.resendOtp, equals('/api/auth/resend-otp'));
      expect(Endpoints.login, equals('/api/auth/login'));
      expect(Endpoints.refresh, equals('/api/auth/refresh'));
      expect(Endpoints.logout, equals('/api/auth/logout'));
    });

    test('Statistics endpoint matches gateway', () {
      expect(Endpoints.statisticsOverview, equals('/api/statistics/overview'));
    });

    test('Infrastructure & Security endpoints match backend', () {
      expect(Endpoints.infraStatus, equals('/api/infra/status'));
      expect(Endpoints.setMonitoringRuleEmail('r1'), equals('/api/monitoring/rules/r1/email'));
      expect(Endpoints.deleteMonitoringRule('r1'), equals('/api/monitoring/rules/r1'));
    });

    test('Task, Document, and Grant routes format correctly', () {
      expect(Endpoints.taskById('123'), equals('/api/tasks/123'));
      expect(Endpoints.taskDocuments('123'), equals('/api/tasks/123/documents'));
      expect(Endpoints.taskDocumentGrants('123', '456'), equals('/api/tasks/123/documents/456/grants'));
      expect(Endpoints.documentById('doc-1'), equals('/api/documents/doc-1'));
      expect(Endpoints.documentPreviewSession('doc-1', 1), equals('/api/documents/doc-1/versions/1/preview-session'));
      expect(Endpoints.grants, equals('/api/permissions/grants'));
      expect(Endpoints.grantById('g-1'), equals('/api/permissions/grants/g-1'));
      expect(Endpoints.grantDelegate('g-1'), equals('/api/permissions/grants/g-1/delegate'));
    });
  });

  group('Domain Model Parsing Tests', () {
    test('VerifyEmail and ResendOtp models serialization', () {
      const verifyReq = VerifyEmailRequest(email: 'test@example.com', code: '123456');
      expect(verifyReq.toJson(), equals({'email': 'test@example.com', 'code': '123456'}));

      final verifyRes = VerifyEmailResponse.fromJson({'verified': true});
      expect(verifyRes.verified, isTrue);

      const resendReq = ResendOtpRequest(email: 'test@example.com');
      expect(resendReq.toJson(), equals({'email': 'test@example.com'}));

      final resendRes = ResendOtpResponse.fromJson({'sent': true});
      expect(resendRes.sent, isTrue);
    });

    test('GrantDto parsing and status properties', () {
      final grantJson = {
        'id': 'g-100',
        'grantor_id': 'user-1',
        'actor_id': 'user-2',
        'resource_type': 'DOCUMENT',
        'resource_id': 'doc-123',
        'document_title': 'Báo cáo tài chính quý 3',
        'permissions': ['PREVIEW', 'DOWNLOAD', 'SHARE', 'DISPOSE'],
        'task_id': 'task-456',
        'expires_at': '2026-12-31T10:00:00.000Z',
        'effective_expires_at': '2026-12-31T10:00:00.000Z',
        'status': 'ACTIVE',
        'revoked_at': null,
        'parent_grant_id': null,
        'created_at': '2026-08-17T00:00:00.000Z',
      };

      final grant = GrantDto.fromJson(grantJson);
      expect(grant.id, equals('g-100'));
      expect(grant.actorId, equals('user-2'));
      expect(grant.documentTitle, equals('Báo cáo tài chính quý 3'));
      expect(grant.permissions, contains('PREVIEW'));
      expect(grant.permissions, contains('DISPOSE'));
      expect(GrantDto.formatPermissionShort('PREVIEW'), equals('Xem trước'));
      expect(GrantDto.formatPermissionShort('SHARE'), equals('Chia sẻ'));
      expect(grant.isActive, isTrue);
      expect(grant.isExpired, isFalse);
    });

    test('SecurityRuleDto parsing with send_alert_email', () {
      final ruleJson = {
        'id': 'rule-1',
        'name': 'Brute force detector',
        'description': 'Detects multiple failed logins',
        'rule_type': 'FAILED_LOGIN',
        'threshold': 5,
        'window_minutes': 15,
        'enabled': true,
        'action': 'BLOCK',
        'send_alert_email': true,
        'created_at': '2026-08-01T00:00:00.000Z',
      };

      final rule = SecurityRuleDto.fromJson(ruleJson);
      expect(rule.name, equals('Brute force detector'));
      expect(rule.sendAlertEmail, isTrue);
      expect(rule.action, equals('BLOCK'));
    });

    test('SecurityAlertDto parsing with metadata', () {
      final alertJson = {
        'id': 'alert-1',
        'rule_id': 'rule-1',
        'severity': 'HIGH',
        'actor_id': 'user-bad',
        'description': 'Repeated denied content access',
        'status': 'OPEN',
        'resolved_at': null,
        'resolved_by': null,
        'created_at': '2026-08-17T12:00:00.000Z',
        'metadata': {
          'count': 6,
          'threshold': 5,
          'action': 'PREVIEW',
          'reason_code': 'GRANT_EXPIRED',
        },
      };

      final alert = SecurityAlertDto.fromJson(alertJson);
      expect(alert.severity, equals('HIGH'));
      expect(alert.isOpen, isTrue);
      expect(alert.metadata?['count'], equals(6));
      expect(alert.metadata?['reason_code'], equals('GRANT_EXPIRED'));
    });

    test('InfraStatusDto parsing and health checks', () {
      final infraJson = {
        'generated_at': '2026-08-17T15:00:00.000Z',
        'rabbitmq': {
          'ok': true,
          'node': 'rabbit@cluster-1',
          'version': '3.13.2',
          'queues': [
            {'name': 'audit.events', 'messages': 0, 'consumers': 1, 'state': 'running'}
          ],
        },
        'minio': {
          'ok': true,
          'total_objects': 42,
          'total_bytes': 1048576,
          'buckets': [
            {'name': 'documents', 'objects': 42, 'bytes': 1048576}
          ],
        },
      };

      final infra = InfraStatusDto.fromJson(infraJson);
      expect(infra.rabbitmq.ok, isTrue);
      expect(infra.rabbitmq.queues.length, equals(1));
      expect(infra.minio.totalObjects, equals(42));
      expect(infra.minio.totalBytes, equals(1048576));
      expect(infra.isHealthy, isTrue);
      expect(infra.status, equals('HEALTHY'));
    });

    test('StatisticsOverviewDto parsing', () {
      final json = {
        'scope': 'ORGANIZATION',
        'range': {'from': '2026-07-01', 'to': '2026-08-01'},
        'summary': {
          'total_tasks': 42,
          'in_progress_tasks': 10,
          'approved_tasks': 25,
          'overdue_tasks': 3,
          'visible_documents': 50,
          'task_documents': 30,
          'security_alerts': 2,
        },
        'task_status': {
          'IN_PROGRESS': 10,
          'APPROVED': 25,
        },
        'task_trend': [
          {'date': '2026-07-15', 'created': 5, 'completed': 4}
        ],
        'recent_activity': [],
        'users': {
          'total': 15,
          'active_employees': 12,
          'locked_users': 1,
        },
      };

      final dto = StatisticsOverviewDto.fromJson(json);
      expect(dto.scope, equals('ORGANIZATION'));
      expect(dto.summary.totalTasks, equals(42));
      expect(dto.summary.inProgressTasks, equals(10));
      expect(dto.summary.approvedTasks, equals(25));
      expect(dto.summary.overdueTasks, equals(3));
      expect(dto.users?.total, equals(15));
      expect(dto.users?.activeEmployees, equals(12));
    });

    test('TaskDto lifecycle status mapping', () {
      expect(TaskStatus.fromString('IN_PROGRESS'), equals(TaskStatus.inProgress));
      expect(TaskStatus.fromString('WAITING_REVIEW'), equals(TaskStatus.waitingReview));
      expect(TaskStatus.fromString('APPROVED'), equals(TaskStatus.approved));
      expect(TaskStatus.approved.toBackendString(), equals('APPROVED'));
    });

    test('UserDto model mapping', () {
      final user = UserDto.fromJson({
        'id': 'user-123',
        'email': 'admin@c17.local',
        'role': 'ADMIN',
        'locked_at': null,
        'capabilities': <String>[],
        'created_at': '2026-08-01T00:00:00.000Z',
      });
      expect(user.isAdmin, isTrue);
      expect(user.isEmployee, isFalse);
      expect(user.isLocked, isFalse);
    });
  });
}
