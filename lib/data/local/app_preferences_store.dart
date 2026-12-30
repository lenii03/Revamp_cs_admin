import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Persistent non-sensitive application preferences & local UI state backed by
/// [SharedPreferences].
class AppPreferencesStore {
  static const String prefsPrefix = 'cs_admin_session.';

  static final String _themeModeKey =
      '$prefsPrefix${base64.encode('themeMode'.codeUnits)}';
  static final String _rememberedLoginIdKey =
      '$prefsPrefix${base64.encode('rememberedLoginId'.codeUnits)}';
  static final String _updaterSkippedVersionKey =
      '$prefsPrefix${base64.encode('updaterSkippedVersion'.codeUnits)}';
  static final String _updaterReminderKey =
      '$prefsPrefix${base64.encode('updaterReminder'.codeUnits)}';
  static final String _forgotEmailQueueKey =
      '$prefsPrefix${base64.encode('listPWDNPIN'.codeUnits)}';

  // Keys from older builds that should never remain on disk.
  static final List<String> _obsoletePersistedKeys = [
    '$prefsPrefix${base64.encode('loginId'.codeUnits)}',
    '$prefsPrefix${base64.encode('permissions'.codeUnits)}',
    '$prefsPrefix${base64.encode('password'.codeUnits)}',
  ];

  SharedPreferences? _prefs;
  final Map<String, String> _memoryFallback = {};

  SharedPreferences? get rawPreferences => _prefs;

  Future<AppPreferencesStore> init() async {
    _prefs = await SharedPreferences.getInstance();
    for (final key in _obsoletePersistedKeys) {
      await _prefs?.remove(key);
    }
    return this;
  }

  /// Stored as `'TRUE'` / `'FALSE'` for compatibility with old CS Admin.
  bool get isLightTheme => _read(_themeModeKey) == 'TRUE';

  Future<void> setLightTheme(bool isLight) =>
      _write(_themeModeKey, isLight ? 'TRUE' : 'FALSE');

  String get rememberedLoginId => _read(_rememberedLoginIdKey);

  Future<void> setRememberedLoginId(String loginId) =>
      _write(_rememberedLoginIdKey, loginId);

  Future<void> clearRememberedLoginId() => _remove(_rememberedLoginIdKey);

  String? get updaterSkippedVersion {
    final value = _read(_updaterSkippedVersionKey);
    return value.isEmpty ? null : value;
  }

  Future<void> setUpdaterSkippedVersion(String? version) async {
    if (version == null || version.isEmpty) {
      await _remove(_updaterSkippedVersionKey);
    } else {
      await _write(_updaterSkippedVersionKey, version);
    }
  }

  String get updaterReminderRaw => _read(_updaterReminderKey);

  Future<void> setUpdaterReminderRaw(String? json) async {
    if (json == null || json.isEmpty) {
      await _remove(_updaterReminderKey);
    } else {
      await _write(_updaterReminderKey, json);
    }
  }

  String get forgotEmailQueueRaw => _read(_forgotEmailQueueKey);

  Future<void> setForgotEmailQueueRaw(String json) =>
      _write(_forgotEmailQueueKey, json);

  String _read(String key) {
    final prefs = _prefs;
    if (prefs == null) return _memoryFallback[key] ?? '';
    return prefs.getString(key) ?? '';
  }

  Future<void> _write(String key, String value) async {
    final prefs = _prefs;
    if (prefs == null) {
      _memoryFallback[key] = value;
      return;
    }
    await prefs.setString(key, value);
  }

  Future<void> _remove(String key) async {
    final prefs = _prefs;
    if (prefs == null) {
      _memoryFallback.remove(key);
      return;
    }
    await prefs.remove(key);
  }
}
