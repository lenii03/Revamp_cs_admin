import 'dart:convert';
import 'dart:io';

import 'package:el_csadmin/data/local/app_preferences_store.dart';
import 'package:el_csadmin/data/local/auth_session_store.dart';
import 'package:el_csadmin/data/local/legacy_storage_migrator.dart';
import 'package:el_csadmin/data/local/secure_key_value_store.dart';
import 'package:encrypt/encrypt.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _InMemorySecureStore implements SecureKeyValueStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AuthSessionStore', () {
    test('keeps activePassword, loginId, and permissions strictly in memory', () async {
      final secureStore = _InMemorySecureStore();
      final authStore = AuthSessionStore(secureStore: secureStore);
      await authStore.init();

      await authStore.saveLoginSession(
        token: 'jwt-abc-123',
        loginId: 'cs_admin_1',
        permissions: 511,
        password: 'SuperSecret!1',
      );

      expect(authStore.token, 'jwt-abc-123');
      expect(authStore.loginId, 'cs_admin_1');
      expect(authStore.permissions, 511);
      expect(authStore.activePassword, 'SuperSecret!1');
      expect(authStore.isAuthenticated, isTrue);

      // Only token goes to OS secure store; nothing goes to SharedPreferences.
      expect(secureStore.values.values, ['jwt-abc-123']);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), isEmpty);

      // Reloading a fresh instance hydrates token only (in-memory fields stay empty).
      final reloaded = AuthSessionStore(secureStore: secureStore);
      await reloaded.init();
      expect(reloaded.token, 'jwt-abc-123');
      expect(reloaded.loginId, isEmpty);
      expect(reloaded.permissions, 0);
      expect(reloaded.activePassword, isEmpty);

      await reloaded.clearSession();
      expect(reloaded.token, isEmpty);
      expect(reloaded.isAuthenticated, isFalse);
      expect(secureStore.values, isEmpty);
    });
  });

  group('AppPreferencesStore', () {
    test('persists typed preferences and purges obsolete session keys on init', () async {
      final obsoleteLoginKey =
          '${AppPreferencesStore.prefsPrefix}${base64.encode('loginId'.codeUnits)}';
      final obsoletePermKey =
          '${AppPreferencesStore.prefsPrefix}${base64.encode('permissions'.codeUnits)}';
      SharedPreferences.setMockInitialValues({
        obsoleteLoginKey: 'stale_admin',
        obsoletePermKey: '511',
      });

      final prefsStore = AppPreferencesStore();
      await prefsStore.init();

      final rawPrefs = await SharedPreferences.getInstance();
      expect(rawPrefs.containsKey(obsoleteLoginKey), isFalse);
      expect(rawPrefs.containsKey(obsoletePermKey), isFalse);

      await prefsStore.setLightTheme(true);
      await prefsStore.setRememberedLoginId('admin1');
      await prefsStore.setUpdaterSkippedVersion('2.0.13');
      await prefsStore.setUpdaterReminderRaw('{"version":"2.0.13"}');
      await prefsStore.setForgotEmailQueueRaw('{"items":[1,2]}');

      final reloaded = AppPreferencesStore();
      await reloaded.init();
      expect(reloaded.isLightTheme, isTrue);
      expect(reloaded.rememberedLoginId, 'admin1');
      expect(reloaded.updaterSkippedVersion, '2.0.13');
      expect(reloaded.updaterReminderRaw, '{"version":"2.0.13"}');
      expect(reloaded.forgotEmailQueueRaw, '{"items":[1,2]}');

      await reloaded.clearRememberedLoginId();
      expect(reloaded.rememberedLoginId, isEmpty);
    });
  });

  group('LegacyStorageMigrator', () {
    test(
      'migrates legacy GetStorage .gs file once, drops password/session metadata, and deletes .gs file',
      () async {
        final tempDir = await Directory.systemTemp.createTemp('cs_admin_mig_');
        addTearDown(() => tempDir.delete(recursive: true));

        final docsDir = Directory('${tempDir.path}\\Documents')..createSync();
        final legacyFile = File('${docsDir.path}\\cs_admin_session.gs');

        final encrypter = Encrypter(
          AES(Key.fromUtf8('R4PxiU3h8YoIrQVowBxM36ZCcENeZ4s1')),
        );
        final iv = IV.fromUtf8('1234567890123456');
        String enc(String v) => encrypter.encrypt(v, iv: iv).base64;

        String b64(String s) => base64.encode(s.codeUnits);
        legacyFile.writeAsStringSync(
          jsonEncode({
            enc(b64('token')): enc('legacy-token-1'),
            enc(b64('themeMode')): enc('TRUE'),
            enc(b64('rememberedLoginId')): enc('cs_legacy'),
            enc(b64('password')): enc('LeakedPassword!'),
            enc(b64('loginId')): enc('stale_login'),
          }),
        );

        final secureStore = _InMemorySecureStore();
        final prefsStore = AppPreferencesStore();
        await prefsStore.init();
        final authStore = AuthSessionStore(secureStore: secureStore);
        await authStore.init();

        await LegacyStorageMigrator.migrateIfNeeded(
          preferencesStore: prefsStore,
          authStore: authStore,
          userProfile: tempDir.path,
        );

        expect(authStore.token, 'legacy-token-1');
        expect(secureStore.values.values, contains('legacy-token-1'));
        expect(prefsStore.isLightTheme, isTrue);
        expect(prefsStore.rememberedLoginId, 'cs_legacy');
        expect(authStore.activePassword, isEmpty);
        expect(authStore.loginId, isEmpty);
        expect(legacyFile.existsSync(), isFalse);

        final prefs = await SharedPreferences.getInstance();
        final persistedValues = prefs
            .getKeys()
            .map((k) => prefs.get(k)?.toString() ?? '')
            .toList();
        expect(persistedValues, isNot(contains('LeakedPassword!')));
        expect(persistedValues, isNot(contains('stale_login')));
      },
    );
  });
}
