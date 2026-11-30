import 'user.dart';

/// Response from `POST /User/login`, matching `DMS.DAL.DTOs.LoginResponseDto`.
class LoginResponse {
  const LoginResponse({
    required this.token,
    required this.expiresAt,
    required this.user,
  });

  final String token;
  final DateTime expiresAt;
  final UserDto user;

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      token: json['token'] as String,
      expiresAt: DateTime.parse(json['expiresAt'] as String).toUtc(),
      user: UserDto.fromJson(json['user'] as Map<String, dynamic>),
    );
  }
}
