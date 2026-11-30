import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../domain/auth_session.dart';
import '../domain/login_request.dart';
import '../domain/register_request.dart';
import '../domain/user.dart';
import 'auth_api.dart';
import 'session_storage.dart';

/// Coordinates authentication API calls and local JWT session persistence.
class AuthRepository {
  AuthRepository(
    this._api,
    this._storage,
    this._tokenBridge,
  );

  final AuthApi _api;
  final SessionStorage _storage;
  final AuthTokenBridge _tokenBridge;

  AuthSession? loadStoredSession() {
    final session = _storage.read();
    _tokenBridge.token = session?.token;
    return session;
  }

  /// Verifies the stored session against `GET /User/me` (clearing only on 401/404).
  Future<AuthSession?> verifyStoredSession() async {
    final session = loadStoredSession();
    if (session == null) return null;

    try {
      final me = await _api.getMe();
      final refreshed = AuthSession(
        token: session.token,
        expiresAt: session.expiresAt,
        username: me.username ?? session.username,
      );
      await _storage.save(refreshed);
      return refreshed;
    } on ApiException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 404) {
        await clearSession();
        return null;
      }
      // Keep stored session when backend is temporarily unreachable, matching AppShell.tsx.
      return session;
    }
  }

  Future<AuthSession> login({
    required String usernameOrEmail,
    required String password,
  }) async {
    final response = await _api.login(
      LoginRequest(usernameOrEmail: usernameOrEmail, password: password),
    );
    final session = AuthSession(
      token: response.token,
      expiresAt: response.expiresAt,
      username: response.user.username,
    );
    _tokenBridge.token = session.token;
    await _storage.save(session);
    return session;
  }

  Future<UserDto> register({
    required String username,
    required String email,
    required String password,
  }) {
    return _api.register(
      RegisterRequest(username: username, email: email, password: password),
    );
  }

  Future<void> clearSession() async {
    _tokenBridge.token = null;
    await _storage.clear();
  }
}

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    ref.watch(authApiProvider),
    ref.watch(sessionStorageProvider),
    ref.watch(authTokenBridgeProvider),
  );
});
