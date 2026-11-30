/// Client-side form validators mirroring `DMS.Business.Models/Validation/`.
class Validators {
  Validators._();

  static final RegExp _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

  static String? usernameOrEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Benutzername oder E-Mail fehlt.';
    if (trimmed.length > 50) return 'Höchstens 50 Zeichen.';
    return null;
  }

  static String? loginPassword(String? value) {
    if (value == null || value.isEmpty) return 'Passwort fehlt.';
    return null;
  }

  static String? username(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Benutzername fehlt.';
    if (trimmed.length > 20) return 'Höchstens 20 Zeichen.';
    return null;
  }

  static String? email(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'E-Mail fehlt.';
    if (!_emailRegex.hasMatch(trimmed)) return 'Keine gültige E-Mail-Adresse.';
    if (trimmed.length > 50) return 'Höchstens 50 Zeichen.';
    return null;
  }

  static String? registerPassword(String? value) {
    if (value == null || value.isEmpty) return 'Passwort fehlt.';
    if (value.length < 6) return 'Mindestens 6 Zeichen.';
    return null;
  }

  static String? confirmPassword(String? value, String password) {
    if (value != password) return 'Passwörter stimmen nicht überein.';
    return null;
  }
}
