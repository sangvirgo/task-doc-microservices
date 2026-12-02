// lib/core/models/document_model.dart

// Document domain models. Never expose object_key, encryption keys, or IVs.

enum SecurityLevel {
  public,
  internal,
  confidential,
  restricted;

  static SecurityLevel fromString(String value) => switch (value) {
        'PUBLIC' => public,
        'CONFIDENTIAL' => confidential,
        'RESTRICTED' => restricted,
        _ => internal,
      };

  String toBackendString() => switch (this) {
        public => 'PUBLIC',
        internal => 'INTERNAL',
        confidential => 'CONFIDENTIAL',
        restricted => 'RESTRICTED',
      };

  String get displayLabel => switch (this) {
        public => 'Công khai',
        internal => 'Nội bộ',
        confidential => 'Mật',
        restricted => 'Hạn chế',
      };
}

enum DocumentStatus {
  active,
  archived,
  disposedEligible,
  disposed,
  disposalFailed;

  static DocumentStatus fromString(String value) => switch (value) {
        'ACTIVE' => active,
        'ARCHIVED' => archived,
        'DISPOSED_ELIGIBLE' => disposedEligible,
        'DISPOSED' => disposed,
        'DISPOSAL_FAILED' => disposalFailed,
        _ => active,
      };

  String get displayLabel => switch (this) {
        active => 'Đang hoạt động',
        archived => 'Đã lưu trữ',
        disposedEligible => 'Đủ điều kiện tiêu hủy',
        disposed => 'Đã tiêu hủy',
        disposalFailed => 'Tiêu hủy thất bại',
      };
}

class DocumentDto {
  const DocumentDto({
    required this.id,
    required this.title,
    required this.documentType,
    required this.ownerId,
    required this.creatorId,
    required this.securityLevel,
    required this.status,
    required this.currentVersion,
    required this.createdAt,
    required this.updatedAt,
    this.retentionPolicy,
    this.archiveStatus,
    this.recordId,
  });

  final String id;
  final String title;
  final String documentType;
  final String ownerId;
  final String creatorId;
  final SecurityLevel securityLevel;
  final DocumentStatus status;
  final int currentVersion;
  final String? retentionPolicy;
  final String? archiveStatus;
  final String? recordId;
  final DateTime createdAt;
  final DateTime updatedAt;

  factory DocumentDto.fromJson(Map<String, dynamic> json) => DocumentDto(
        id: (json['id'] ?? '') as String,
        title: (json['title'] ?? '') as String,
        documentType: (json['document_type'] ?? json['documentType'] ?? '') as String,
        ownerId: (json['owner_id'] ?? json['ownerId'] ?? '') as String,
        creatorId: (json['creator_id'] ?? json['creatorId'] ?? '') as String,
        securityLevel: SecurityLevel.fromString(
            (json['security_level'] ?? json['securityLevel']) as String? ?? 'INTERNAL'),
        status: DocumentStatus.fromString(
            (json['status'] as String?) ?? 'ACTIVE'),
        currentVersion: (json['current_version'] as num? ?? json['currentVersion'] as num?)?.toInt() ?? 1,
        retentionPolicy: (json['retention_policy'] ?? json['retentionPolicy']) as String?,
        archiveStatus: (json['archive_status'] ?? json['archiveStatus']) as String?,
        recordId: (json['record_id'] ?? json['recordId']) as String?,
        createdAt: json['created_at'] != null
            ? DateTime.parse(json['created_at'] as String)
            : DateTime.now(),
        updatedAt: json['updated_at'] != null
            ? DateTime.parse(json['updated_at'] as String)
            : DateTime.now(),
      );
}

class DocumentVersionDto {
  const DocumentVersionDto({
    required this.id,
    required this.documentId,
    required this.version,
    this.checksum,
    required this.fileSize,
    required this.mimeType,
    required this.createdBy,
    required this.createdAt,
    this.signature,
  });

  final String id;
  final String documentId;
  final int version;
  final String? checksum;
  final int fileSize;
  final String mimeType;
  final String createdBy;
  final DateTime createdAt;
  final String? signature;

  String get fileSizeDisplay {
    if (fileSize < 1024) return '${fileSize}B';
    if (fileSize < 1024 * 1024) {
      return '${(fileSize / 1024).toStringAsFixed(1)}KB';
    }
    return '${(fileSize / (1024 * 1024)).toStringAsFixed(1)}MB';
  }

  factory DocumentVersionDto.fromJson(Map<String, dynamic> json) =>
      DocumentVersionDto(
        id: (json['id'] ?? '') as String,
        documentId: (json['document_id'] ?? json['documentId'] ?? '') as String,
        version: (json['version'] as num?)?.toInt() ?? 1,
        checksum: json['checksum'] as String?,
        fileSize: (json['file_size'] as num? ?? json['fileSize'] as num?)?.toInt() ?? 0,
        mimeType: (json['mime_type'] ?? json['mimeType'] ?? 'application/octet-stream') as String,
        createdBy: (json['created_by'] ?? json['createdBy'] ?? '') as String,
        createdAt: json['created_at'] != null
            ? DateTime.parse(json['created_at'] as String)
            : DateTime.now(),
        signature: json['signature'] as String?,
      );
}

/// Download ticket — single-use, must not be reused after redemption.
class DownloadTicketDto {
  const DownloadTicketDto({
    required this.id,
    required this.documentId,
    required this.version,
    required this.actorId,
    required this.expiresAt,
  });

  final String id;
  final String documentId;
  final int version;
  final String actorId;
  final DateTime expiresAt;

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  factory DownloadTicketDto.fromJson(Map<String, dynamic> json) =>
      DownloadTicketDto(
        id: (json['id'] ?? '') as String,
        documentId: (json['document_id'] ?? json['documentId'] ?? '') as String,
        version: (json['version'] as num?)?.toInt() ?? 1,
        actorId: (json['actor_id'] ?? json['actorId'] ?? '') as String,
        expiresAt: json['expires_at'] != null
            ? DateTime.parse(json['expires_at'] as String)
            : (json['expiresAt'] != null
                ? DateTime.parse(json['expiresAt'] as String)
                : DateTime.now().add(const Duration(hours: 1))),
      );
}

class UploadDocumentRequest {
  const UploadDocumentRequest({
    required this.title,
    required this.documentType,
    this.ownerId,
    this.securityLevel = SecurityLevel.internal,
    this.retentionPolicy,
    this.declaredStateSecret = false,
  });

  final String title;
  final String documentType;
  final String? ownerId;
  final SecurityLevel securityLevel;
  final String? retentionPolicy;
  final bool declaredStateSecret;

  Map<String, String> toFormFields() => {
        'title': title,
        'document_type': documentType,
        if (ownerId != null && ownerId!.isNotEmpty) 'owner_id': ownerId!,
        'security_level': securityLevel.toBackendString(),
        if (retentionPolicy != null && retentionPolicy!.isNotEmpty)
          'retention_policy': retentionPolicy!,
        'declared_state_secret': declaredStateSecret.toString(),
      };
}

class PreviewSessionDto {
  const PreviewSessionDto({
    required this.id,
    required this.documentId,
    required this.version,
    required this.pageCount,
    required this.expiresAt,
    this.totalPages,
    this.mimeType,
    this.canDownload = false,
    this.title,
  });

  final String id;
  final String documentId;
  final int version;
  final int pageCount;
  final DateTime expiresAt;
  final int? totalPages;
  final String? mimeType;
  final bool canDownload;
  final String? title;

  int get effectiveTotalPages => totalPages ?? pageCount;

  factory PreviewSessionDto.fromJson(Map<String, dynamic> json) {
    final caps = json['capabilities'] as Map<String, dynamic>?;
    final canDownload = caps != null ? (caps['download'] == true) : false;

    return PreviewSessionDto(
      id: (json['id'] ?? '') as String,
      documentId: (json['document_id'] ?? json['documentId'] ?? '') as String,
      version: (json['version'] as num?)?.toInt() ?? 1,
      pageCount:
          ((json['page_count'] ?? json['pageCount']) as num?)?.toInt() ?? 0,
      expiresAt: json['expires_at'] != null
          ? DateTime.parse(json['expires_at'] as String)
          : (json['expiresAt'] != null
              ? DateTime.parse(json['expiresAt'] as String)
              : DateTime.now().add(const Duration(minutes: 30))),
      totalPages: ((json['total_pages'] ?? json['totalPages']) as num?)?.toInt(),
      mimeType: (json['mime_type'] ?? json['mimeType']) as String?,
      canDownload: canDownload,
      title: json['title'] as String?,
    );
  }
}
