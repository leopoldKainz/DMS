/// Payload for `POST /User/login`, matching `DMS.DAL.DTOs.LoginDto`.
class LoginRequest {
  const LoginRequest({
    required this.usernameOrEmail,
    required this.password,
  });

  final String usernameOrEmail;
  final String password;

  Map<String, dynamic> toJson() {
    return {
      'usernameOrEmail': usernameOrEmail,
      'password': password,
    };
  }
}
