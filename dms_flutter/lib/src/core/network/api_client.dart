import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';

/// Function returning the active JWT bearer token, if any.
typedef TokenReader = String? Function();

/// Callback invoked when an authenticated request receives HTTP 401.
typedef UnauthorizedCallback = Future<void> Function();

/// Creates a configured [Dio] HTTP client for the DMS API.
Dio createDioClient({
  required String baseUrl,
  required TokenReader readToken,
  required UnauthorizedCallback onUnauthorized,
}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 60),
      sendTimeout: const Duration(seconds: 60),
    ),
  );

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) {
        final token = readToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (error, handler) async {
        final hadAuthHeader =
            error.requestOptions.headers.containsKey('Authorization');
        if (error.response?.statusCode == 401 && hadAuthHeader) {
          await onUnauthorized();
        }
        handler.next(error);
      },
    ),
  );

  return dio;
}

/// Mutable bridge allowing [dioProvider] to read the current token and notify auth on 401
/// without creating a provider dependency cycle.
class AuthTokenBridge {
  String? token;
  UnauthorizedCallback? onUnauthorized;
}

final authTokenBridgeProvider = Provider<AuthTokenBridge>((ref) {
  return AuthTokenBridge();
});

final dioProvider = Provider<Dio>((ref) {
  final baseUrl = ref.watch(apiBaseUrlProvider);
  final bridge = ref.watch(authTokenBridgeProvider);

  return createDioClient(
    baseUrl: baseUrl,
    readToken: () => bridge.token,
    onUnauthorized: () async {
      await bridge.onUnauthorized?.call();
    },
  );
});
