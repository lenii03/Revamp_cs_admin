// ignore_for_file: avoid_print, depend_on_referenced_packages

import 'dart:io';

import 'package:image/image.dart' as img;

import 'release_manager.dart';

/// Result of validating a single brand configuration.
class BrandValidationReport {
  final String brandId;
  final List<String> passed = [];
  final List<String> warnings = [];
  final List<String> errors = [];

  BrandValidationReport(this.brandId);

  bool get isSuccess => errors.isEmpty;

  void pass(String check) => passed.add(check);
  void warn(String message) => warnings.add(message);
  void error(String message) => errors.add(message);
}

/// Comprehensive validator for CS Admin white-label brand assets and configs.
class BrandValidator {
  final Directory rootDir;

  BrandValidator({Directory? root}) : rootDir = root ?? Directory.current;

  File _file(String relativePath) =>
      File('${rootDir.path}/$relativePath'.replaceAll(r'\', '/'));

  Directory _dir(String relativePath) =>
      Directory('${rootDir.path}/$relativePath'.replaceAll(r'\', '/'));

  /// Validate a specific brand by its [brandId].
  BrandValidationReport validateBrand(String brandId) {
    final report = BrandValidationReport(brandId);

    final useAppUpdate = _validateBrandConfig(brandId, report);
    _validateReleaseHistory(brandId, report);
    _validateMasterIcon(brandId, report);
    _validateVisualAssets(brandId, report);
    _validateUpdateKey(brandId, useAppUpdate, report);

    return report;
  }

  /// Discover all available brand IDs by inspecting `app_config/brands` and `lib/app_config/configs`.
  List<String> discoverBrandIds() {
    final brandIds = <String>{};

    final brandsDir = _dir('app_config/brands');
    if (brandsDir.existsSync()) {
      for (final entity in brandsDir.listSync()) {
        if (entity is Directory) {
          brandIds.add(entity.uri.pathSegments.where((s) => s.isNotEmpty).last);
        }
      }
    }

    final configsDir = _dir('lib/app_config/configs');
    if (configsDir.existsSync()) {
      for (final file in configsDir.listSync().whereType<File>()) {
        final name = file.uri.pathSegments.last;
        if (name.endsWith('_config.dart')) {
          brandIds.add(name.replaceAll('_config.dart', ''));
        }
      }
    }

    final sorted = brandIds.toList()..sort();
    return sorted;
  }

  /// Validate all discovered brands.
  List<BrandValidationReport> validateAll() {
    return discoverBrandIds().map(validateBrand).toList();
  }

  // ---------------------------------------------------------------------------
  // Validation Steps
  // ---------------------------------------------------------------------------

  bool _validateBrandConfig(String brandId, BrandValidationReport report) {
    final configFile = _file('lib/app_config/configs/${brandId}_config.dart');
    if (!configFile.existsSync()) {
      report.error('Dart config file not found: ${configFile.path}');
      return false;
    }
    report.pass('Dart config file exists');

    final content = configFile.readAsStringSync();

    // 1. Class declaration
    final classMatch = RegExp(
      r'class\s+([A-Za-z0-9_]+)\s+extends\s+BrandConfig',
    ).firstMatch(content);
    if (classMatch == null) {
      report.error("Config class must extend 'BrandConfig'");
    } else {
      report.pass('Config class extends BrandConfig (${classMatch.group(1)})');
    }

    String? extract(String getter) {
      final match = RegExp(
        getter + r"""\s*=>\s*['"]([^'"]+)['"]""",
      ).firstMatch(content);
      return match?.group(1);
    }

    // 2. brandId
    final extractedBrandId = extract('brandId');
    if (extractedBrandId == null || extractedBrandId.isEmpty) {
      report.error("Getter 'brandId' is missing or empty");
    } else if (extractedBrandId != brandId) {
      report.error(
        "Getter 'brandId' ('$extractedBrandId') does not match filename brandId ('$brandId')",
      );
    } else if (!RegExp(r'^[a-z0-9_]+$').hasMatch(extractedBrandId)) {
      report.error(
        "Getter 'brandId' must be lowercase alphanumeric with underscores only",
      );
    } else {
      report.pass("brandId is valid ('$extractedBrandId')");
    }

    // 3. appName (defaults to 'CS Admin' in BrandConfig)
    final appName = extract('appName') ?? 'CS Admin';
    if (appName.trim().isEmpty) {
      report.error("Getter 'appName' cannot be empty");
    } else {
      report.pass("appName is valid ('$appName')");
    }

    // 4. securitiesCode
    final securitiesCode = extract('securitiesCode');
    if (securitiesCode == null || securitiesCode.trim().isEmpty) {
      report.error("Getter 'securitiesCode' is missing or empty");
    } else if (!RegExp(r'^[A-Z0-9]{2,6}$').hasMatch(securitiesCode)) {
      report.warn(
        "securitiesCode '$securitiesCode' does not follow uppercase 2-6 char format (e.g. RDV, EL, AF, OD)",
      );
    } else {
      report.pass("securitiesCode is valid ('$securitiesCode')");
    }

    // 5. securitiesName
    final securitiesName = extract('securitiesName');
    if (securitiesName == null || securitiesName.trim().isEmpty) {
      report.error("Getter 'securitiesName' is missing or empty");
    } else {
      report.pass("securitiesName is valid ('$securitiesName')");
    }

    // 6. execName (defaults to 'cs_admin.exe' in BrandConfig)
    final execName = extract('execName') ?? 'cs_admin.exe';
    if (execName.trim().isEmpty) {
      report.error("Getter 'execName' cannot be empty");
    } else if (RegExp(r'[\\/:*?"<>|]').hasMatch(execName)) {
      report.error("execName '$execName' contains illegal filename characters");
    } else {
      report.pass("execName is valid ('$execName')");
    }

    // 7. bundleId
    final bundleId = extract('bundleId');
    if (bundleId == null || bundleId.trim().isEmpty) {
      report.error("Getter 'bundleId' is missing or empty");
    } else if (!RegExp(
      r'^[a-zA-Z][a-zA-Z0-9_]*(\.[a-zA-Z][a-zA-Z0-9_]*)+$',
    ).hasMatch(bundleId)) {
      report.error(
        "bundleId '$bundleId' is not a valid reverse-DNS format (e.g. com.company.csadmin)",
      );
    } else {
      report.pass("bundleId is valid ('$bundleId')");
    }

    // 8. innoSetupAppId
    final innoSetupAppId = extract('innoSetupAppId');
    if (innoSetupAppId == null || innoSetupAppId.trim().isEmpty) {
      report.error("Getter 'innoSetupAppId' is missing or empty");
    } else if (!RegExp(
      r'^\{\{[A-Fa-f0-9]{8}-[A-Fa-f0-9]{4}-[A-Fa-f0-9]{4}-[A-Fa-f0-9]{4}-[A-Fa-f0-9]{12}\}$',
    ).hasMatch(innoSetupAppId)) {
      report.error(
        "innoSetupAppId '$innoSetupAppId' does not match Inno Setup GUID format '{{XXXXXXXX-XXXX-XXXX-XXXX-XXXXXXXXXXXX}'",
      );
    } else {
      report.pass("innoSetupAppId is valid ('$innoSetupAppId')");
    }

    // 9. Auto-update config check
    final useAppUpdate = parseUseAppUpdate(content);
    final appcastUrl = extract('appcastUrl');
    final hasDefaultServers = RegExp(
      r'^\s*(?!//).*BrandServerPreset\s*\(',
      multiLine: true,
    ).hasMatch(content);
    if (useAppUpdate) {
      if (appcastUrl == null || appcastUrl.trim().isEmpty) {
        if (hasDefaultServers) {
          report.pass(
            'appcastUrl omitted; derives /appcast/cs-admin/appcast.xml from server origin',
          );
        } else {
          report.error(
            "useAppUpdate is true, but neither 'appcastUrl' nor 'defaultServers' is configured",
          );
        }
      } else {
        final uri = Uri.tryParse(appcastUrl.trim());
        final ok =
            uri != null &&
            uri.hasAuthority &&
            (uri.scheme == 'http' || uri.scheme == 'https');
        if (!ok) {
          report.error("appcastUrl '$appcastUrl' is not a valid http(s) URL");
        } else {
          report.pass("appcastUrl is valid ('$appcastUrl')");
        }
      }
    } else {
      report.pass('Auto-update disabled (useAppUpdate => false)');
    }

    return useAppUpdate;
  }

  void _validateReleaseHistory(String brandId, BrandValidationReport report) {
    final releasesFile = ReleaseManager.releasesJsonFile(
      brandId,
      root: rootDir,
    );
    if (!releasesFile.existsSync()) {
      report.error(
        'Release history not found: app_config/brands/$brandId/releases.json',
      );
      return;
    }

    try {
      final history = ReleaseManager.load(brandId, root: rootDir);
      final errors = ReleaseManager.validateHistory(
        history,
        expectedBrandId: brandId,
      );
      if (errors.isNotEmpty) {
        for (final err in errors) {
          report.error(err);
        }
      } else {
        report.pass(
          "releases.json is valid (latest version: '${history.latestVersion}', ${history.releases.length} release(s))",
        );
      }
    } catch (e) {
      report.error('Failed to parse releases.json: $e');
    }
  }

  void _validateMasterIcon(String brandId, BrandValidationReport report) {
    final iconFile = _file('app_config/brands/$brandId/icon.png');
    if (!iconFile.existsSync()) {
      report.error('Master icon not found: app_config/brands/$brandId/icon.png');
      return;
    }

    final bytes = iconFile.readAsBytesSync();
    if (bytes.isEmpty) {
      report.error('Master icon is empty (0 bytes)');
      return;
    }

    final fileSizeKB = (bytes.length / 1024).toStringAsFixed(1);
    final image = img.decodePng(bytes);
    if (image == null) {
      report.error('Master icon is not a valid PNG image');
      return;
    }

    if (image.width != image.height) {
      report.error(
        'Master icon is not square (${image.width}x${image.height}). Width and height must be equal.',
      );
    } else {
      report.pass('Master icon is square (${image.width}x${image.height})');
    }

    if (image.width < 512) {
      report.error(
        'Master icon resolution is too low (${image.width}x${image.height}). Minimum required: 512x512.',
      );
    } else {
      report.pass(
        'Master icon resolution is healthy (${image.width}x${image.height})',
      );
    }

    if (bytes.length > 2 * 1024 * 1024) {
      report.warn(
        'Master icon file size is large ($fileSizeKB KB). Recommended: < 1.5 MB.',
      );
    } else {
      report.pass('Master icon file size is healthy ($fileSizeKB KB)');
    }

    final customIco = _file('app_config/brands/$brandId/app_icon.ico');
    final alternateIco = _file('app_config/brands/$brandId/icon.ico');
    final icoFile = customIco.existsSync()
        ? customIco
        : (alternateIco.existsSync() ? alternateIco : null);
    if (icoFile != null) {
      final icoBytes = icoFile.readAsBytesSync();
      if (icoBytes.isNotEmpty) {
        report.pass(
          'Custom Windows icon found: ${icoFile.uri.pathSegments.last} (${(icoBytes.length / 1024).toStringAsFixed(1)} KB)',
        );
      } else {
        report.warn(
          'Custom Windows icon is empty: ${icoFile.uri.pathSegments.last}',
        );
      }
    }
  }

  void _validateVisualAssets(String brandId, BrandValidationReport report) {
    final assetsDir = _dir('app_config/brands/$brandId/assets');
    if (!assetsDir.existsSync()) {
      report.error(
        'Assets directory not found: app_config/brands/$brandId/assets/',
      );
      return;
    }

    const requiredAssets = {
      'launcher_logo.png': 1 * 1024 * 1024,
      'login_illustration.png': 2 * 1024 * 1024,
    };

    for (final entry in requiredAssets.entries) {
      final fileName = entry.key;
      final maxSizeBytes = entry.value;
      final file = File('${assetsDir.path}/$fileName'.replaceAll(r'\', '/'));

      if (!file.existsSync()) {
        report.error(
          "Required asset '$fileName' is missing in app_config/brands/$brandId/assets/",
        );
        continue;
      }

      final bytes = file.readAsBytesSync();
      if (bytes.isEmpty) {
        report.error("Asset '$fileName' is empty (0 bytes)");
        continue;
      }

      final sizeKB = (bytes.length / 1024).toStringAsFixed(1);
      if (bytes.length > maxSizeBytes) {
        report.warn(
          "Asset '$fileName' file size is large ($sizeKB KB, budget: ${(maxSizeBytes / 1024).round()} KB)",
        );
      } else {
        report.pass("Asset '$fileName' file size is within budget ($sizeKB KB)");
      }

      final decoded = img.decodeImage(bytes);
      if (decoded == null) {
        report.error("Asset '$fileName' could not be decoded as a valid image");
      } else {
        report.pass(
          "Asset '$fileName' is valid (${decoded.width}x${decoded.height})",
        );
      }
    }
  }

  void _validateUpdateKey(
    String brandId,
    bool useAppUpdate,
    BrandValidationReport report,
  ) {
    if (!useAppUpdate) return;
    final brandPub = _file(
      'app_config/brands/$brandId/update/windows_update_pub.pem',
    );
    final sharedPub = _file('assets/update/windows_update_pub.pem');
    if (brandPub.existsSync()) {
      report.pass(
        'Per-brand ECDSA public key present (app_config/brands/$brandId/update/windows_update_pub.pem)',
      );
    } else if (sharedPub.existsSync()) {
      report.warn(
        'No per-brand ECDSA public key; falling back to shared assets/update/windows_update_pub.pem',
      );
    } else {
      report.error(
        'ECDSA public key missing for update-enabled brand "$brandId". Run `app_config keys generate --brand $brandId`.',
      );
    }
  }
}
