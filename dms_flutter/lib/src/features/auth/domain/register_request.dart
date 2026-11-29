/// Payload for `POST /User/register`, matching `DMS.DAL.DTOs.CreateUserDto`.
class RegisterRequest {
  const RegisterRequest({
    required this.username,
    required this.email,
    required this.password,
  });

  final String username;
  final String email;
  final String password;

  Map<String, dynamic> toJson() {
    return {
      'username': username,
      'email': email,
      'password': password,
    };
  }
}
