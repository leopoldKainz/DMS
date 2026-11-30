import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/documents_api.dart';
import '../domain/document.dart';
import '../domain/document_user.dart';

/// Loads metadata for a single document via `GET /Document/{id}`.
final documentDetailProvider = FutureProvider.autoDispose
    .family<DocumentDto, String>((ref, documentId) {
  return ref.watch(documentsApiProvider).getDocument(documentId);
});

/// Loads owner and collaborators via `GET /Document/{id}/users`.
final documentUsersProvider = FutureProvider.autoDispose
    .family<List<DocumentUserDto>, String>((ref, documentId) {
  return ref.watch(documentsApiProvider).getDocumentUsers(documentId);
});

/// Downloads raw bytes for inline preview (`pdf` or images) via `GET /Document/{id}/download`.
final documentFileBytesProvider = FutureProvider.autoDispose
    .family<Uint8List, String>((ref, documentId) {
  return ref.watch(documentsApiProvider).downloadDocumentBytes(documentId);
});
