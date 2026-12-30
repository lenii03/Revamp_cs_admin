import 'dart:convert';
import 'dart:io';

import 'package:encrypt/encrypt.dart';

import 'app_preferences_store.dart';
import 'auth_session_store.dart';

/// Handles one-time migration from the old GetStorage file
/// (`Documents/cs_admin_session.gs`) into [AppPreferencesStore] and
/// [AuthSessionStore], discarding any legacy persisted password/session
/// metadata and deleting the old `.gs` file.
class LegacyStorageMigrator {
  LegacyStorageMigrator._();

  static const String _migratedFromGsKey =
      '${AppPreferencesStore.prefsPrefix}__migrated_from_gs_v1';
  static const String _legacyAesKeyPrefix = 'R4PxiU3h8YoIrQVowBxM36ZCcENeZ4s1';
  static const String _legacyAesIv = '1234567890123456';

  static final String _tokenKey = base64.encode('token'.codeUnits);
  static final String _themeModeKey = base64.encode('themeMode'.codeUnits);
  static final String _rememberedLoginIdKey = base64.encode(
    'rememberedLoginId'.codeUnits,
  );
  static final String _updaterSkippedVersionKey = base64.encode(
    'updaterSkippedVersion'.codeUnits,
  );
  static final String _updaterReminderKey = base64.encode(
    'updaterReminder'.codeUnits,
  );

  /// Key used by both Neo CS Admin (legacy) and the old CS Admin `.gs` queue
  /// files (`Debug_CS_ADMIN.gs` / `CS_ADMIN.gs`).
  static final String legacyForgotEmailQueueKey = base64.encode(
    'listPWDNPIN'.codeUnits,
  );

  static Future<void> migrateIfNeeded({
    required AppPreferencesStore preferencesStore,
    required AuthSessionStore authStore,
    String legacyStorageName = 'cs_admin_session',
    String? userProfile,
  }) async {
    final prefs = preferencesStore.rawPreferences;
    if (prefs == null || prefs.getBool(_migratedFromGsKey) == true) return;

    final profileDir = userProfile ?? Platform.environment['USERPROFILE'];
    if (profileDir == null || profileDir.isEmpty) {
      await prefs.setBool(_migratedFromGsKey, true);
      return;
    }

    final legacyFile = File('$profileDir\\Documents\\$legacyStorageName.gs');
    if (!await legacyFile.exists()) {
      await prefs.setBool(_migratedFromGsKey, true);
      return;
    }

    try {
      final raw = jsonDecode(await legacyFile.readAsString());
      if (raw is Map) {
        final keyText =
            '$_legacyAesKeyPrefix${legacyStorageName}qVowBxM36ZCcE'.substring(
              0,
              32,
            );
        final encrypter = Encrypter(AES(Key.fromUtf8(keyText)));
        final iv = IV.fromUtf8(_legacyAesIv);

        String tryDecrypt(String value) {
          if (value.isEmpty) return '';
          try {
            return encrypter.decrypt(Encrypted.fromBase64(value), iv: iv);
          } catch (_) {
            return '';
          }
        }

        for (final entry in raw.entries) {
          final decodedKey = tryDecrypt(entry.key.toString());
          if (decodedKey.isEmpty) continue;

          final decodedValue = tryDecrypt(entry.value?.toString() ?? '');
          if (decodedValue.isEmpty) continue;

          if (decodedKey == _tokenKey) {
            if (authStore.token.isEmpty) {
              await authStore.setToken(decodedValue);
            }
          } else if (decodedKey == _themeModeKey) {
            if (!preferencesStore.isLightTheme && decodedValue == 'TRUE') {
              await preferencesStore.setLightTheme(true);
            }
          } else if (decodedKey == _rememberedLoginIdKey) {
            if (preferencesStore.rememberedLoginId.isEmpty) {
              await preferencesStore.setRememberedLoginId(decodedValue);
            }
          } else if (decodedKey == _updaterSkippedVersionKey) {
            if (preferencesStore.updaterSkippedVersion == null) {
              await preferencesStore.setUpdaterSkippedVersion(decodedValue);
            }
          } else if (decodedKey == _updaterReminderKey) {
            if (preferencesStore.updaterReminderRaw.isEmpty) {
              await preferencesStore.setUpdaterReminderRaw(decodedValue);
            }
          } else if (decodedKey == legacyForgotEmailQueueKey) {
            if (preferencesStore.forgotEmailQueueRaw.isEmpty) {
              await preferencesStore.setForgotEmailQueueRaw(decodedValue);
            }
          }
          // Legacy password, loginId, permissions, and unused keys are
          // intentionally discarded.
        }
      }
    } catch (_) {
      // Ignore corrupt legacy file and proceed to delete it below.
    }

    try {
      await legacyFile.delete();
    } catch (_) {}

    await prefs.setBool(_migratedFromGsKey, true);
  }
}
