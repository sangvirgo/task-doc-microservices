// lib/core/models/record_model.dart

// Records, Transfer Package, and Retention Disposal domain models.

enum RecordStatus { open, sealed }

class RecordEntryDto {
  const RecordEntryDto({
    required this.id,
    required this.recordId,
    required this.documentId,
    required this.documentVersionId,
    required this.addedAt,
  });

  final String id;
  final String recordId;
  final String documentId;
  final String documentVersionId;
  final DateTime addedAt;

  factory RecordEntryDto.fromJson(Map<String, dynamic> json) => RecordEntryDto(
        id: json['id'] as String,
        recordId: json['record_id'] as String,
        documentId: json['document_id'] as String,
        documentVersionId: json['document_version_id'] as String,
        addedAt: DateTime.parse(json['added_at'] as String),
      );
}

class RecordDto {
  const RecordDto({
    required this.id,
    required this.title,
    required this.status,
    required this.creatorId,
    required this.createdAt,
    required this.updatedAt,
    this.description,
    this.entries = const [],
  });

  final String id;
  final String title;
  final String? description;
  final RecordStatus status;
  final String creatorId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<RecordEntryDto> entries;

  factory RecordDto.fromJson(Map<String, dynamic> json) => RecordDto(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String?,
        status: (json['status'] as String?) == 'SEALED'
            ? RecordStatus.sealed
            : RecordStatus.open,
        creatorId: json['creator_id'] as String,
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: DateTime.parse(json['updated_at'] as String),
        entries: (json['entries'] as List<dynamic>?)
                ?.map((e) => RecordEntryDto.fromJson(e as Map<String, dynamic>))
                .toList() ??
            const [],
      );

  String get statusLabel =>
      status == RecordStatus.sealed ? 'Sealed' : 'Open';
}

enum TransferPackageStatus {
  draft,
  submitted,
  receivedChecking,
  accepted,
  rejected,
  archived;

  static TransferPackageStatus fromString(String value) => switch (value) {
        'SUBMITTED' => submitted,
        'RECEIVED_CHECKING' => receivedChecking,
        'ACCEPTED' => accepted,
        'REJECTED' => rejected,
        'ARCHIVED' => archived,
        _ => draft,
      };

  String get displayLabel => switch (this) {
        draft => 'Draft',
        submitted => 'Submitted',
        receivedChecking => 'Under Review',
        accepted => 'Accepted',
        rejected => 'Rejected',
        archived => 'Archived',
      };
}

class TransferPackageDto {
  const TransferPackageDto({
    required this.id,
    required this.recordId,
    required this.submitterId,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
    this.rejectionReason,
  });

  final String id;
  final String recordId;
  final String? submitterId;
  final TransferPackageStatus status;
  final String? rejectionReason;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory TransferPackageDto.fromJson(Map<String, dynamic> json) =>
      TransferPackageDto(
        id: json['id'] as String,
        recordId: json['record_id'] as String,
        submitterId: json['submitter_id'] as String?,
        status: TransferPackageStatus.fromString(
            json['status'] as String? ?? 'DRAFT'),
        rejectionReason: json['rejection_reason'] as String?,
        createdAt: DateTime.parse(json['created_at'] as String),
        updatedAt: DateTime.parse(json['updated_at'] as String),
      );
}

class RetentionHoldDto {
  const RetentionHoldDto({
    required this.id,
    required this.documentId,
    required this.reason,
    required this.placedBy,
    required this.placedAt,
    this.releasedAt,
  });

  final String id;
  final String documentId;
  final String reason;
  final String placedBy;
  final DateTime placedAt;
  final DateTime? releasedAt;

  bool get isReleased => releasedAt != null;

  factory RetentionHoldDto.fromJson(Map<String, dynamic> json) =>
      RetentionHoldDto(
        id: json['id'] as String,
        documentId: json['document_id'] as String,
        reason: json['reason'] as String,
        placedBy: json['placed_by'] as String,
        placedAt: DateTime.parse(json['placed_at'] as String),
        releasedAt: json['released_at'] != null
            ? DateTime.tryParse(json['released_at'] as String)
            : null,
      );
}

class DisposalApprovalDto {
  const DisposalApprovalDto({
    required this.id,
    required this.documentId,
    required this.approverId,
    required this.reason,
    required this.approvedAt,
  });

  final String id;
  final String documentId;
  final String approverId;
  final String reason;
  final DateTime approvedAt;

  factory DisposalApprovalDto.fromJson(Map<String, dynamic> json) =>
      DisposalApprovalDto(
        id: json['id'] as String,
        documentId: json['document_id'] as String,
        approverId: json['approver_id'] as String,
        reason: json['reason'] as String,
        approvedAt: DateTime.parse(json['approved_at'] as String),
      );
}
