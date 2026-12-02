// test/records_and_retention_test.dart

import 'package:flutter_test/flutter_test.dart';
import 'package:c17_mobile/core/api/endpoints.dart';
import 'package:c17_mobile/core/models/record_model.dart';

void main() {
  group('Records and Retention Endpoints', () {
    test('Record endpoints format correctly', () {
      expect(Endpoints.records, equals('/api/records'));
      expect(Endpoints.recordById('rec-1'), equals('/api/records/rec-1'));
      expect(Endpoints.recordEntries('rec-1'), equals('/api/records/rec-1/entries'));
      expect(Endpoints.sealRecord('rec-1'), equals('/api/records/rec-1/seal'));
    });

    test('Transfer Package endpoints format correctly', () {
      expect(Endpoints.transferPackages, equals('/api/transfer-packages'));
      expect(Endpoints.transferPackageById('pkg-1'), equals('/api/transfer-packages/pkg-1'));
      expect(Endpoints.submitPackage('pkg-1'), equals('/api/transfer-packages/pkg-1/submit'));
      expect(Endpoints.receivePackage('pkg-1'), equals('/api/transfer-packages/pkg-1/receive'));
      expect(Endpoints.acceptPackage('pkg-1'), equals('/api/transfer-packages/pkg-1/accept'));
      expect(Endpoints.rejectPackage('pkg-1'), equals('/api/transfer-packages/pkg-1/reject'));
      expect(Endpoints.archivePackage('pkg-1'), equals('/api/transfer-packages/pkg-1/archive'));
    });

    test('Retention & Disposal endpoints format correctly', () {
      expect(Endpoints.checkEligibility, equals('/api/retention-disposal/check-eligibility'));
      expect(Endpoints.approveDisposal, equals('/api/retention-disposal/approve-disposal'));
      expect(Endpoints.executeDisposal, equals('/api/retention-disposal/execute-disposal'));
      expect(Endpoints.holds, equals('/api/retention-disposal/holds'));
      expect(Endpoints.releaseHold('h-1'), equals('/api/retention-disposal/holds/h-1/release'));
      expect(Endpoints.disposalApprovals, equals('/api/retention-disposal/approvals'));
    });
  });

  group('Record & Retention Domain Models', () {
    test('RecordDto and RecordEntryDto JSON parsing', () {
      final json = {
        'id': 'rec-100',
        'title': 'Hồ sơ quyết toán năm 2026',
        'description': 'Bao gồm báo cáo tài chính và biên bản nghiệm thu',
        'status': 'SEALED',
        'creator_id': 'user-1',
        'created_at': '2026-08-15T08:00:00.000Z',
        'updated_at': '2026-08-16T09:00:00.000Z',
        'entries': [
          {
            'id': 'entry-1',
            'record_id': 'rec-100',
            'document_id': 'doc-1',
            'document_version_id': 'ver-1',
            'added_at': '2026-08-15T09:00:00.000Z',
          }
        ],
      };

      final record = RecordDto.fromJson(json);
      expect(record.id, equals('rec-100'));
      expect(record.title, equals('Hồ sơ quyết toán năm 2026'));
      expect(record.status, equals(RecordStatus.sealed));
      expect(record.statusLabel, equals('Sealed'));
      expect(record.entries.length, equals(1));
      expect(record.entries.first.documentId, equals('doc-1'));
    });

    test('TransferPackageDto JSON parsing and status mapping', () {
      final json = {
        'id': 'pkg-100',
        'record_id': 'rec-100',
        'submitter_id': 'user-1',
        'status': 'RECEIVED_CHECKING',
        'rejection_reason': null,
        'created_at': '2026-08-17T10:00:00.000Z',
        'updated_at': '2026-08-17T11:00:00.000Z',
      };

      final pkg = TransferPackageDto.fromJson(json);
      expect(pkg.id, equals('pkg-100'));
      expect(pkg.recordId, equals('rec-100'));
      expect(pkg.status, equals(TransferPackageStatus.receivedChecking));
      expect(pkg.status.displayLabel, equals('Under Review'));
    });

    test('RetentionHoldDto JSON parsing and release state', () {
      final activeHoldJson = {
        'id': 'hold-1',
        'document_id': 'doc-1',
        'reason': 'Thanh tra kiểm toán độc lập',
        'placed_by': 'user-legal',
        'placed_at': '2026-08-01T00:00:00.000Z',
        'released_at': null,
      };

      final activeHold = RetentionHoldDto.fromJson(activeHoldJson);
      expect(activeHold.isReleased, isFalse);
      expect(activeHold.reason, equals('Thanh tra kiểm toán độc lập'));

      final releasedHoldJson = {
        'id': 'hold-2',
        'document_id': 'doc-1',
        'reason': 'Vụ kiện kết thúc',
        'placed_by': 'user-legal',
        'placed_at': '2026-08-01T00:00:00.000Z',
        'released_at': '2026-08-15T00:00:00.000Z',
      };

      final releasedHold = RetentionHoldDto.fromJson(releasedHoldJson);
      expect(releasedHold.isReleased, isTrue);
    });

    test('DisposalApprovalDto JSON parsing', () {
      final approvalJson = {
        'id': 'app-1',
        'document_id': 'doc-expired',
        'approver_id': 'user-director',
        'reason': 'Hết hạn lưu trữ 5 năm theo quy định',
        'approved_at': '2026-08-18T10:00:00.000Z',
      };

      final approval = DisposalApprovalDto.fromJson(approvalJson);
      expect(approval.id, equals('app-1'));
      expect(approval.documentId, equals('doc-expired'));
      expect(approval.reason, contains('5 năm'));
    });
  });
}
