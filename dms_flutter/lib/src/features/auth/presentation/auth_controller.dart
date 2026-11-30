import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../data/auth_repository.dart';
import '../domain/auth_session.dart';
import '../domain/user.dart';

/// Manages the active authenticated session, verifying persisted tokens on startup.
class AuthController extends AsyncNotifier<AuthSession?> {
  @override
  Future<AuthSession?> build() async {
    final repo = ref.watch(authRepositoryProvider);
    final bridge = ref.watch(authTokenBridgeProvider);
    bridge.onUnauthorized = logout;
    return repo.verifyStoredSession();
  }

  Future<void> login({
    required String usernameOrEmail,
    required String password,
  }) async {
    final repo = ref.read(authRepositoryProvider);
    final session = await repo.login(
      usernameOrEmail: usernameOrEmail.trim(),
      password: password,
    );
    state = AsyncData(session);
  }

  Future<UserDto> register({
    required String username,
    required String email,
    required String password,
  }) {
    final repo = ref.read(authRepositoryProvider);
    return repo.register(
      username: username.trim(),
      email: email.trim(),
      password: password,
    );
  }

  Future<void> logout() async {
    final repo = ref.read(authRepositoryProvider);
    await repo.clearSession();
    state = const AsyncData(null);
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, AuthSession?>(AuthController.new);
