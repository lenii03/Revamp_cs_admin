import 'dart:io';

import 'package:el_csadmin/app_config/app_config.dart';
import 'package:el_csadmin/app_config/configs/evergreen_config.dart';
import 'package:el_csadmin/app_config/configs/rendezvous_config.dart';
import 'package:el_csadmin/core/config/app_update_config.dart';
import 'package:el_csadmin/core/network/server_config.dart';
import 'package:el_csadmin/core/theme/src/app_colors.dart';
import 'package:el_csadmin/features/updater/data/appcast/appcast_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app_config/brand_validator.dart';
import '../../app_config/release_manager.dart';

class _TestBrandWithDefaults extends BrandConfig {
  @override
  String get brandId => 'test_brand';

  @override
  String get securitiesCode => 'TST';

  @override
  String get securitiesName => 'Test Securities';

  @override
  String get bundleId => 'com.test.csadmin';

  @override
  String get innoSetupAppId => '{{11111111-1111-1111-1111-111111111111}';

  @override
  Color get primaryColor => const Color(0xFF123456);

  @override
  Color get primaryDarkColor => const Color(0xFF654321);

  @override
  List<BrandServerPreset> get defaultServers => const [
    BrandServerPreset(
      id: 'primary',
      name: 'Primary',
      address: 'cs.test.co.id:29001/csAdmin',
      isSecure: true,
      isDefault: true,
    ),
    BrandServerPreset(
      id: 'drc',
      name: 'DRC',
      address: 'drc.test.co.id:29001/csAdmin',
      isSecure: true,
    ),
  ];

  @override
  bool get useAppUpdate => true;

  @override
  String? get appcastUrl => 'https://cs.test.co.id/appcast/cs-admin/appcast.xml';
}

void main() {
  tearDown(() {
    AppConfig.overrideConfig = null;
  });

  group('BrandRegistry & BrandValidator', () {
    test('registers all 4 brands with CS Admin name and cs_admin.exe binary', () {
      expect(
        BrandRegistry.all.map((b) => b.brandId),
        containsAll(['rendezvous', 'evergreen', 'harita', 'danareksa']),
      );

      final ids = <String>{};
      final guids = <String>{};
      for (final brand in BrandRegistry.all) {
        expect(ids.add(brand.brandId), isTrue, reason: 'Duplicate brandId');
        expect(
          guids.add(brand.innoSetupAppId),
          isTrue,
          reason: 'Duplicate innoSetupAppId',
        );
        expect(brand.appName, 'CS Admin');
        expect(brand.execName, 'cs_admin.exe');
      }
    });

    test('BrandValidator passes all discovered brands without errors', () {
      final validator = BrandValidator();
      final reports = validator.validateAll();
      expect(reports.length, greaterThanOrEqualTo(4));
      for (final report in reports) {
        expect(
          report.isSuccess,
          isTrue,
          reason:
              'Brand ${report.brandId} failed validation: ${report.errors.join('; ')}',
        );
      }
    });
  });

  group('AppConfig dynamic color & updater resolution', () {
    test('AppColors reflects overridden brand primary colors', () {
      AppConfig.overrideConfig = RendezvousConfig();
      expect(AppColors.primaryColor, const Color(0xFF06B6D4));

      AppConfig.overrideConfig = EvergreenConfig();
      expect(AppColors.primaryColor, const Color(0xFF087A3D));
      expect(AppColors.primaryDark, const Color(0xFF10B981));

      AppConfig.overrideConfig = _TestBrandWithDefaults();
      expect(AppColors.primaryColor, const Color(0xFF123456));
      expect(AppColors.primaryDark, const Color(0xFF654321));
    });

    test('AppUpdateConfig.resolved uses brand appcastUrl in release mode', () {
      AppConfig.overrideConfig = EvergreenConfig();
      final releaseCfg = AppUpdateConfig.resolved(isDebug: false);
      expect(releaseCfg.isEnabled, isTrue);
      expect(
        releaseCfg.appcastUrl,
        'https://greenvest.evergreensekuritas.co.id:29001/appcast/cs-admin/appcast.xml',
      );

      final debugCfg = AppUpdateConfig.resolved(isDebug: true);
      expect(debugCfg.isEnabled, isFalse);

      AppConfig.overrideConfig = RendezvousConfig();
      expect(AppUpdateConfig.resolved(isDebug: false).isEnabled, isFalse);
    });
  });

  group('ServerConfig default + custom override', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('uses brand default server when no custom server is saved', () async {
      AppConfig.overrideConfig = _TestBrandWithDefaults();

      expect(await ServerConfig.hasCustomServer(), isFalse);
      expect(
        await ServerConfig.getBaseUrl(),
        'https://cs.test.co.id:29001/csAdmin/',
      );
      expect(
        await ServerConfig.getAddressInput(),
        'cs.test.co.id:29001/csAdmin',
      );
      expect(await ServerConfig.isSecure(), isTrue);
    });

    test('prefers custom saved server and restores default on reset', () async {
      AppConfig.overrideConfig = _TestBrandWithDefaults();

      await ServerConfig.saveServer('192.168.10.50:8080/custom', secure: false);
      expect(await ServerConfig.hasCustomServer(), isTrue);
      expect(
        await ServerConfig.getBaseUrl(),
        'http://192.168.10.50:8080/custom/',
      );
      expect(await ServerConfig.isSecure(), isFalse);

      await ServerConfig.resetToDefault();
      expect(await ServerConfig.hasCustomServer(), isFalse);
      expect(
        await ServerConfig.getBaseUrl(),
        'https://cs.test.co.id:29001/csAdmin/',
      );
    });
  });

  group('ReleaseManager appcast.xml compatibility with AppcastDocument', () {
    test('rendered appcast.xml parses cleanly with CS Admin updater', () {
      final history = const BrandReleaseHistory(brandId: 'evergreen')
          .upsertWindowsRelease(
            version: '2.0.13+14',
            artifact: const ReleaseArtifact(
              file: '2.0.13_14/CSAdmin-2.0.13-win64.zip',
              length: 12345678,
              sha256: 'abc123def456',
              ecdsaSignature: 'MEUCIQDemoSignature==',
            ),
            urgency: 'forced',
            below: '2.0.10+11',
            notes: const ['Added multi-brand support', 'Fixed login layout'],
            timestampUtc: DateTime.utc(2026, 12, 28, 10, 0, 0),
          );

      final xml = ReleaseManager.renderAppcastXml(
        history: history,
        appName: 'CS Admin',
      );
      final parsed = AppcastDocument.parse(xml);
      final releases = parsed.history(
        platform: 'windows',
        feedUrl: Uri.parse(
          'https://greenvest.evergreensekuritas.co.id:29001/appcast/cs-admin/appcast.xml',
        ),
      );

      expect(releases, hasLength(1));
      final rel = releases.single;
      expect(rel.version.full, '2.0.13+14');
      expect(rel.displayVersion, '2.0.13');
      expect(rel.sizeInBytes, 12345678);
      expect(rel.ecdsaSignature, 'MEUCIQDemoSignature==');
      expect(rel.isCritical, isTrue);
      expect(rel.isForced, isTrue);
      expect(rel.forcedBelow?.full, '2.0.10+11');
      expect(
        rel.downloadUrl.toString(),
        'https://greenvest.evergreensekuritas.co.id:29001/appcast/cs-admin/2.0.13_14/CSAdmin-2.0.13-win64.zip',
      );
      expect(rel.notesFor('en'), contains('Added multi-brand support'));
    });

    test('releases.json files exist and pass validation for all brands', () {
      for (final brandId in ['rendezvous', 'evergreen', 'harita', 'danareksa']) {
        final file = ReleaseManager.releasesJsonFile(brandId);
        expect(file.existsSync(), isTrue);
        final history = ReleaseManager.load(brandId);
        expect(
          ReleaseManager.validateHistory(history, expectedBrandId: brandId),
          isEmpty,
        );
      }
    });
  });

  test('canonical .current_brand defaults to rendezvous', () {
    final f = File('.current_brand');
    expect(f.existsSync(), isTrue);
    expect(f.readAsStringSync().trim(), 'rendezvous');
  });
}
