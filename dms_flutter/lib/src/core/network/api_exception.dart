import 'dart:convert';

import 'package:dio/dio.dart';

/// Represents an error returned by the DMS backend or network layer.
class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.isUnreachable = false,
  });

  final String message;
  final int? statusCode;
  final bool isUnreachable;

  /// Converts a [DioException] into a user-facing [ApiException].
  factory ApiException.fromDio(DioException error) {
    final response = error.response;
    if (response == null) {
      return const ApiException(
        message: 'Die API ist nicht erreichbar. Läuft sie auf Port 8080?',
        isUnreachable: true,
      );
    }

    final status = response.statusCode;
    if (status != null && status >= 502) {
      return ApiException(
        statusCode: status,
        message: 'Die API ist nicht erreichbar. Läuft sie auf Port 8080?',
        isUnreachable: true,
      );
    }

    return ApiException(
      statusCode: status,
      message: _extractMessage(response.data, status),
    );
  }

  static String _extractMessage(dynamic data, int? status) {
    if (data == null) return status != null ? 'HTTP $status' : 'Unbekannter Fehler';

    if (data is Map<String, dynamic>) {
      final fromMap = _readProblemMap(data);
      if (fromMap != null) return fromMap;
    }

    if (data is String) {
      final trimmed = data.trim();
      if (trimmed.isEmpty) {
        return status != null ? 'HTTP $status' : 'Unbekannter Fehler';
      }
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map<String, dynamic>) {
          final fromMap = _readProblemMap(decoded);
          if (fromMap != null) return fromMap;
        }
      } catch (_) {
        return trimmed;
      }
      return trimmed;
    }

    if (data is List<int>) {
      final text = utf8.decode(data, allowMalformed: true).trim();
      if (text.isNotEmpty) {
        return _extractMessage(text, status);
      }
    }

    return status != null ? 'HTTP $status' : 'Unbekannter Fehler';
  }

  static String? _readProblemMap(Map<String, dynamic> problem) {
    final errors = problem['errors'];
    if (errors is Map) {
      final messages = <String>[];
      for (final value in errors.values) {
        if (value is List) {
          for (final item in value) {
            if (item != null) messages.add(item.toString());
          }
        } else if (value != null) {
          messages.add(value.toString());
        }
      }
      if (messages.isNotEmpty) return messages.join(' ');
    }

    final detail = problem['detail'];
    if (detail is String && detail.isNotEmpty) return detail;

    final title = problem['title'];
    if (title is String && title.isNotEmpty) return title;

    return null;
  }

  @override
  String toString() => message;
}
