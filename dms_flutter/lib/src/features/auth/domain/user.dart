/// Authenticated or visible user data matching `DMS.DAL.DTOs.UserDto`.
class UserDto {
  const UserDto({
    required this.id,
    required this.username,
    required this.email,
    required this.createdAt,
  });

  final String id;
  final String? username;
  final String? email;
  final DateTime createdAt;

  factory UserDto.fromJson(Map<String, dynamic> json) {
    return UserDto(
      id: json['id'] as String,
      username: json['username'] as String?,
      email: json['email'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
