import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../domain/login_request.dart';
import '../domain/login_response.dart';
import '../domain/register_request.dart';
import '../domain/user.dart';

/// HTTP client wrapper for `UserController` endpoints.
class AuthApi {
  AuthApi(this._dio);

  final Dio _dio;

  Future<LoginResponse> login(LoginRequest request) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/User/login',
        data: request.toJson(),
      );
      return LoginResponse.fromJson(response.data!);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<UserDto> register(RegisterRequest request) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/User/register',
        data: request.toJson(),
      );
      return UserDto.fromJson(response.data!);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<UserDto> getMe() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/User/me',
        options: Options(receiveTimeout: const Duration(seconds: 5)),
      );
      return UserDto.fromJson(response.data!);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}

final authApiProvider = Provider<AuthApi>((ref) {
  return AuthApi(ref.watch(dioProvider));
});
