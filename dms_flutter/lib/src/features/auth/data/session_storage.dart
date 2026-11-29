import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/app_config.dart';
import '../domain/auth_session.dart';

/// Stores and retrieves the JWT session in [SharedPreferences].
class SessionStorage {
  SessionStorage(this._prefs);

  static const String _sessionKey = 'dms.session';

  final SharedPreferences _prefs;

  AuthSession? read() {
    final raw = _prefs.getString(_sessionKey);
    if (raw == null || raw.isEmpty) return null;

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final session = AuthSession.fromJson(decoded);
      if (session.isExpired) {
        clear();
        return null;
      }
      return session;
    } catch (_) {
      clear();
      return null;
    }
  }

  Future<void> save(AuthSession session) async {
    await _prefs.setString(_sessionKey, jsonEncode(session.toJson()));
  }

  Future<void> clear() async {
    await _prefs.remove(_sessionKey);
  }
}

final sessionStorageProvider = Provider<SessionStorage>((ref) {
  return SessionStorage(ref.watch(sharedPreferencesProvider));
});
