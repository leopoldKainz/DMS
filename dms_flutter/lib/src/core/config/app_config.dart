import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Application configuration, including API base URL resolution for emulators.
class AppConfig {
  AppConfig._();

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String _prefsKey = 'dms.api_base_url';

  /// Maximum upload size per file (50 MB), matching `DocumentController.MaxUploadBytes`.
  static const int maxUploadBytes = 50 * 1024 * 1024;

  /// Default API base URL appropriate for the active runtime platform.
  static String get defaultBaseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _normalizeUrl(_envBaseUrl);
    }
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://10.0.2.2:8080';
    }
    return 'http://localhost:8080';
  }

  static String _normalizeUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.endsWith('/')) {
      return trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  static String? readOverride(SharedPreferences prefs) {
    final value = prefs.getString(_prefsKey);
    if (value == null || value.trim().isEmpty) return null;
    return _normalizeUrl(value);
  }

  static Future<void> writeOverride(SharedPreferences prefs, String? url) async {
    if (url == null || url.trim().isEmpty) {
      await prefs.remove(_prefsKey);
    } else {
      await prefs.setString(_prefsKey, _normalizeUrl(url));
    }
  }
}

/// Provides the initialized [SharedPreferences] instance.
///
/// Must be overridden in [ProviderScope] at app startup.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('sharedPreferencesProvider must be overridden');
});

/// Holds the active API base URL and persists optional emulator/device overrides.
class ApiBaseUrlNotifier extends Notifier<String> {
  @override
  String build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return AppConfig.readOverride(prefs) ?? AppConfig.defaultBaseUrl;
  }

  Future<void> setBaseUrl(String? url) async {
    final prefs = ref.read(sharedPreferencesProvider);
    await AppConfig.writeOverride(prefs, url);
    state = AppConfig.readOverride(prefs) ?? AppConfig.defaultBaseUrl;
  }
}

final apiBaseUrlProvider = NotifierProvider<ApiBaseUrlNotifier, String>(
  ApiBaseUrlNotifier.new,
);
