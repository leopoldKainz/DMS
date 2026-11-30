import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../domain/document.dart';
import '../domain/document_user.dart';

/// Platform-neutral file payload for `POST /Document/upload`.
class UploadFileInput {
  const UploadFileInput({
    required this.name,
    required this.size,
    this.path,
    this.bytes,
  });

  final String name;
  final int size;
  final String? path;
  final Uint8List? bytes;
}

/// HTTP client wrapper for `DocumentController` endpoints.
class DocumentsApi {
  DocumentsApi(this._dio);

  final Dio _dio;

  Future<List<DocumentDto>> listDocuments() async {
    try {
      final response = await _dio.get<List<dynamic>>('/Document');
      return _parseDocuments(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<DocumentDto>> searchDocuments(String query) async {
    try {
      final response = await _dio.get<List<dynamic>>(
        '/Document/search',
        queryParameters: {'query': query},
      );
      return _parseDocuments(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<DocumentDto> getDocument(String id) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/Document/$id');
      return DocumentDto.fromJson(response.data!);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<DocumentUserDto>> getDocumentUsers(String id) async {
    try {
      final response = await _dio.get<List<dynamic>>('/Document/$id/users');
      final list = response.data ?? const <dynamic>[];
      return list
          .map((item) => DocumentUserDto.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<Uint8List> downloadDocumentBytes(String id) async {
    try {
      final response = await _dio.get<List<int>>(
        '/Document/$id/download',
        options: Options(responseType: ResponseType.bytes),
      );
      return Uint8List.fromList(response.data ?? const <int>[]);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<List<DocumentDto>> uploadDocuments(
    List<UploadFileInput> files, {
    void Function(int sent, int total)? onSendProgress,
  }) async {
    try {
      final multipartFiles = <MultipartFile>[];
      for (final file in files) {
        if (file.path != null) {
          multipartFiles.add(
            await MultipartFile.fromFile(file.path!, filename: file.name),
          );
        } else if (file.bytes != null) {
          multipartFiles.add(
            MultipartFile.fromBytes(file.bytes!, filename: file.name),
          );
        }
      }

      final formData = FormData();
      for (final part in multipartFiles) {
        formData.files.add(MapEntry('files', part));
      }

      final response = await _dio.post<List<dynamic>>(
        '/Document/upload',
        data: formData,
        onSendProgress: onSendProgress,
      );
      return _parseDocuments(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<void> deleteDocument(String id) async {
    try {
      await _dio.delete<void>('/Document/$id');
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  List<DocumentDto> _parseDocuments(List<dynamic>? raw) {
    final list = raw ?? const <dynamic>[];
    return list
        .map((item) => DocumentDto.fromJson(item as Map<String, dynamic>))
        .toList();
  }
}

final documentsApiProvider = Provider<DocumentsApi>((ref) {
  return DocumentsApi(ref.watch(dioProvider));
});
