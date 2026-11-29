/// OCR pipeline state matching `DMS.DAL.Enums.OcrStatus`.
enum OcrStatus {
  pending('Ausstehend'),
  processing('Läuft …'),
  done('Abgeschlossen'),
  failed('Fehlgeschlagen');

  const OcrStatus(this.label);

  final String label;

  static OcrStatus? fromApi(String? value) {
    if (value == null || value.isEmpty) return null;
    switch (value.toLowerCase()) {
      case 'pending':
        return OcrStatus.pending;
      case 'processing':
        return OcrStatus.processing;
      case 'done':
        return OcrStatus.done;
      case 'failed':
        return OcrStatus.failed;
      default:
        return null;
    }
  }
}

/// Document metadata matching `DMS.DAL.DTOs.DocumentMetadataDto`.
class DocumentMetadata {
  const DocumentMetadata({
    this.contentType,
    this.pageCount,
  });

  final String? contentType;
  final int? pageCount;

  factory DocumentMetadata.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const DocumentMetadata();
    return DocumentMetadata(
      contentType: json['contentType'] as String?,
      pageCount: (json['pageCount'] as num?)?.toInt(),
    );
  }
}

/// Document transfer object matching `DMS.DAL.DTOs.DocumentDto`.
class DocumentDto {
  const DocumentDto({
    required this.id,
    required this.name,
    required this.type,
    required this.size,
    required this.createdAt,
    this.updatedOn,
    this.ocrStatus,
    this.metadata = const DocumentMetadata(),
  });

  final String id;
  final String name;
  final String type;
  final int size;
  final DateTime createdAt;
  final DateTime? updatedOn;
  final OcrStatus? ocrStatus;
  final DocumentMetadata metadata;

  String get fileName => type.isEmpty ? name : '$name.$type';

  factory DocumentDto.fromJson(Map<String, dynamic> json) {
    return DocumentDto(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      type: json['type'] as String? ?? '',
      size: (json['size'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedOn: json['updatedOn'] != null
          ? DateTime.parse(json['updatedOn'] as String)
          : null,
      ocrStatus: OcrStatus.fromApi(json['ocrStatus'] as String?),
      metadata: DocumentMetadata.fromJson(
        json['metadata'] as Map<String, dynamic>?,
      ),
    );
  }
}
