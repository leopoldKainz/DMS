/// Persisted JWT session matching `Session` in `DMS.Web/src/api/http.ts`.
class AuthSession {
  const AuthSession({
    required this.token,
    required this.expiresAt,
    required this.username,
  });

  final String token;
  final DateTime expiresAt;
  final String? username;

  bool get isExpired => !expiresAt.isAfter(DateTime.now().toUtc());

  Map<String, dynamic> toJson() {
    return {
      'token': token,
      'expiresAt': expiresAt.toUtc().toIso8601String(),
      'username': username,
    };
  }

  factory AuthSession.fromJson(Map<String, dynamic> json) {
    return AuthSession(
      token: json['token'] as String,
      expiresAt: DateTime.parse(json['expiresAt'] as String).toUtc(),
      username: json['username'] as String?,
    );
  }
}
