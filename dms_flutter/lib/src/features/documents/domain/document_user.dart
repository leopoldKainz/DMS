/// Document access permission matching `DMS.DAL.Enums.Permission`.
enum DocumentPermission {
  owner('Besitzer'),
  user('Benutzer');

  const DocumentPermission(this.label);

  final String label;

  static DocumentPermission fromApi(String? value) {
    return value?.toLowerCase() == 'owner'
        ? DocumentPermission.owner
        : DocumentPermission.user;
  }
}

/// Document collaborator entry matching `DMS.DAL.DTOs.UserDocumentDto`.
class DocumentUserDto {
  const DocumentUserDto({
    required this.userId,
    required this.username,
    required this.documentId,
    required this.documentName,
    required this.permission,
    required this.createdAt,
  });

  final String userId;
  final String? username;
  final String documentId;
  final String? documentName;
  final DocumentPermission permission;
  final DateTime createdAt;

  factory DocumentUserDto.fromJson(Map<String, dynamic> json) {
    return DocumentUserDto(
      userId: json['userId'] as String,
      username: json['username'] as String?,
      documentId: json['documentId'] as String? ?? '',
      documentName: json['documentName'] as String?,
      permission: DocumentPermission.fromApi(json['permission'] as String?),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
