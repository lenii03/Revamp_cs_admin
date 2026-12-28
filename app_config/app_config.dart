// ignore_for_file: avoid_print, depend_on_referenced_packages

import 'dart:convert';
import 'dart:io';

import 'package:image/image.dart' as img;
import 'package:xml/xml.dart';

import 'brand_validator.dart';
import 'ecdsa_signer.dart';
import 'release_manager.dart';

const String canonicalBrand = 'rendezvous';

const List<String> brandSensitiveFiles = [
  'pubspec.yaml',
  'windows/CMakeLists.txt',
  'windows/runner/Runner.rc',
  'windows/runner/main.cpp',
  'windows/runner/resources/app_icon.ico',
  'lib/app_config/active_brand_config.g.dart',
  '.current_brand',
  'assets/images/launcher_logo.png',
  'assets/images/login_illustration.png',
  'assets/update/windows_update_pub.pem',
];

const List<String> _runtimeLeftoverFiles = [
  'csLog.csv',
  'update.log',
  'testing.txt',
  'config',
];

Future<void> main(List<String> args) async {
  _ensureHooksInstalled();

  if (args.isEmpty) {
    _printHelp();
    return;
  }

  final command = args[0].toLowerCase();

  switch (command) {
    case 'apply':
      if (args.length < 2) {
        print('❌ Error: Brand name missing.');
        print('Usage: app_config apply <brand_name>');
        _listAvailableBrands();
        exit(1);
      }
      _applyBrand(args[1].toLowerCase());
      break;

    case 'reset':
      print('🔄 Resetting to canonical base brand ($canonicalBrand)...');
      _applyBrand(canonicalBrand);
      break;

    case 'list':
      _listAvailableBrands();
      break;

    case 'status':
      _showStatus();
      break;

    case 'validate':
      _validateBrands(args.length > 1 ? args[1].toLowerCase() : null);
      break;

    case 'release':
    case 'build':
      await _handleReleaseCommand(args.sublist(1));
      break;

    case 'installer':
      await _handleReleaseCommand([
        '--installer',
        '--skip-build',
        ...args.sublist(1),
      ]);
      break;

    case 'zip':
      await _handleReleaseCommand([
        '--zip',
        '--skip-build',
        ...args.sublist(1),
      ]);
      break;

    case 'appcast':
      await _handleReleaseCommand([
        '--appcast',
        '--skip-build',
        ...args.sublist(1),
      ]);
      break;

    case 'keys':
      _handleKeysCommand(args.sublist(1));
      break;

    case 'open':
      _openReleaseFolder(args.sublist(1));
      break;

    case 'gui':
      _launchGui();
      break;

    case 'check-commit':
      _checkCommit();
      break;

    case 'install-hooks':
      _installHooks();
      break;

    case 'help':
    case '--help':
    case '-h':
      _printHelp();
      break;

    default:
      print('❌ Unknown command: $command');
      _printHelp();
      exit(1);
  }
}

void _printHelp() {
  print('''
======================================================
  CS Admin Brand Switcher & Windows Release CLI
======================================================
Usage:
  app_config apply <brand_name>   Switch brand (rendezvous, evergreen, harita, danareksa)
  app_config reset                Reset to canonical default brand ($canonicalBrand)
  app_config list                 List all available brand configurations
  app_config status               Show currently active brand
  app_config validate [brand]     Validate brand configs, assets, and update keys

Windows Release & Packaging:
  app_config release              Interactive wizard (mode, bump, urgency, notes)
  app_config release windows      Build Flutter Windows & assemble runtime bundle in release/<brand>/
  app_config release --appcast [bump] [urgency]
                                  Build, sign ZIP (ECDSA P-256), and update releases.json/CHANGELOG.md/appcast.xml
                                  bump:    none | revision | patch | minor | major | x.y.z+n
                                  urgency: normal | critical | forced (alias: force)
  app_config release --installer  Build Flutter & compile Inno Setup installer
  app_config release --zip        Build Flutter & create portable ZIP archive
  app_config release --complete [bump] [urgency]
                                  Complete pipeline: Build + Setup.exe + Appcast (or portable ZIP when useAppUpdate => false)
  app_config appcast [bump] [urgency]
                                  Shortcut: Package Appcast only (skips Flutter build)
  app_config installer            Shortcut: Compile Inno Setup installer only (skips Flutter build)
  app_config zip                  Shortcut: Create portable ZIP only (skips Flutter build)
  app_config open [brand]         Open release/<brand>/ output directory in Explorer

Flags:
  -b, --brand <name>              Specify target brand (defaults to active brand)
  -a, --appcast [bump] [urgency]  Build & package Appcast release + update release history
  -i, --installer                 Compile Inno Setup installer
  -z, --zip                       Create portable ZIP archive
  -c, --complete [bump] [urgency] Execute complete packaging pipeline
  --bump <type>                   Explicit version bump (none|revision|patch|minor|major)
  --update-type <type>            Explicit update urgency (normal|critical|forced)
  --version <x.y.z+n>             Explicit target SemVer version
  --below <x.y.z+n>               Optional threshold version for critical/forced updates
  --notes <text>                  Release notes (separate items with ';' or newlines)
  --notes-file <path>             Read release notes from a text/markdown file
  --base-url <url>                Optional base URL prefix for appcast enclosure links
  --key <path>                    Custom ECDSA P-256 private key path for Appcast ZIP signing
  --openssl <path>                Custom path to openssl executable
  --dll-dir <path>                Custom folder containing VC++ runtime DLLs
  --allow-unsigned                Allow Appcast packaging without ECDSA signature (testing only)
  -y, --yes                       Non-interactive mode (accept defaults without prompting)
  --skip-build, --no-build        Skip Flutter compilation and package existing build
  -o, --open                      Automatically open output directory in Explorer
  --clean                         Clean Windows release output subfolder before building

ECDSA Update Signing Keys (per brand):
  app_config keys status [--brand <id>] [--json]
                                  Inspect ECDSA P-256 private/public key status & OpenSSL path
  app_config keys generate [--brand <id>] [--force]
                                  Generate a new ECDSA P-256 keypair for the brand

Other:
  app_config gui                  Launch graphical desktop studio (Windows)
  app_config install-hooks        Install .githooks/pre-commit brand guard
''');
}

// =============================================================================
// Brand Switching & Status
// =============================================================================

void _launchGui() {
  print('🚀 Launching CS Admin Brand Manager & Release Studio GUI...');
  final pythonCommand = Platform.isWindows ? 'python' : 'python3';
  try {
    Process.start(
      pythonCommand,
      ['app_config/gui.py'],
      mode: ProcessStartMode.detached,
    );
    print('✓ GUI launched successfully in background.');
  } catch (e) {
    print('❌ Failed to launch GUI via $pythonCommand: $e');
    print('👉 Run directly: python app_config/gui.py (or double-click app_config_gui.bat)');
  }
}

void _openReleaseFolder(List<String> subArgs) {
  String? targetBrand;
  for (final arg in subArgs) {
    if (!arg.startsWith('-')) {
      targetBrand = arg.toLowerCase();
    }
  }
  final brand = targetBrand ?? _getCurrentBrand();
  final releaseOutDir = Directory('release/$brand');
  if (!releaseOutDir.existsSync()) {
    releaseOutDir.createSync(recursive: true);
  }
  final winPath = releaseOutDir.absolute.path.replaceAll('/', r'\');
  print('📂 Opening release directory in Explorer: $winPath');
  if (Platform.isWindows) {
    Process.run('explorer.exe', [winPath]);
  }
}

void _showStatus() {
  final currentBrand = _getCurrentBrand();
  print('📌 Currently active brand: $currentBrand');

  final configFile = File('lib/app_config/configs/${currentBrand}_config.dart');
  if (configFile.existsSync()) {
    final info = _parseBrandConfig(configFile);
    print('   App Name:    ${info['appName']}');
    print('   Version:     ${info['appVersion']}');
    print('   Binary Name: ${info['binaryName']}.exe');
    print('   Company:     ${info['securitiesName']} (${info['securitiesCode']})');
    print('   Bundle ID:   ${info['bundleId']}');
    print('   Auto-Update: ${info['useAppUpdate'] == 'true' ? 'Enabled (${info['appcastUrl']})' : 'Disabled'}');
  }
}

String _getCurrentBrand() {
  final currentBrandFile = File('.current_brand');
  if (currentBrandFile.existsSync()) {
    final value = currentBrandFile.readAsStringSync().trim();
    if (value.isNotEmpty) return value;
  }
  return canonicalBrand;
}

void _listAvailableBrands() {
  final configsDir = Directory('lib/app_config/configs');
  if (!configsDir.existsSync()) {
    print('❌ Configs directory not found: ${configsDir.path}');
    return;
  }

  final currentBrand = _getCurrentBrand();
  print('📋 Available Brands:');

  final files = configsDir
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('_config.dart'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  for (final file in files) {
    final basename = file.uri.pathSegments.last;
    final brandId = basename.replaceAll('_config.dart', '');
    final info = _parseBrandConfig(file);
    final isActive = brandId == currentBrand;
    final marker = isActive ? '✅ [ACTIVE] ' : '   ';
    final updateTag = info['useAppUpdate'] == 'true' ? ' [Auto-Update]' : '';
    print(
      '$marker• $brandId -> "${info['appName']}" (${info['securitiesName']}) v${info['appVersion']} (${info['binaryName']}.exe)$updateTag',
    );
  }
}

Map<String, String> _parseBrandConfig(File file) {
  final content = file.readAsStringSync();

  String extract(String getterName, String fallback) {
    final pattern = RegExp(
      getterName + r"""\s*=>\s*['"]([^'"]+)['"]""",
      multiLine: true,
    );
    final match = pattern.firstMatch(content);
    return match?.group(1) ?? fallback;
  }

  final classNameMatch = RegExp(
    r'class\s+([A-Za-z0-9_]+)\s+extends\s+BrandConfig',
  ).firstMatch(content);
  final className = classNameMatch?.group(1) ?? 'RendezvousConfig';

  final basename = file.uri.pathSegments.last;
  final brandId = basename.replaceAll('_config.dart', '');
  final appName = extract('appName', 'CS Admin');
  final rawExecName = extract('execName', 'cs_admin.exe');
  final securitiesCode = extract('securitiesCode', 'RDV');
  final securitiesName = extract('securitiesName', 'Rendezvous Online Trading');
  final bundleId = extract('bundleId', 'com.rendezvous.csadmin');
  final innoSetupAppId = extract(
    'innoSetupAppId',
    '{{5B6A2E31-7D4C-4B9E-8F1A-10C8D4E2F901}',
  );
  final appcastUrl = extract('appcastUrl', '');
  final appVersion = ReleaseManager.getLatestVersion(brandId);

  final binaryName = rawExecName.toLowerCase().endsWith('.exe')
      ? rawExecName.substring(0, rawExecName.length - 4)
      : rawExecName;

  final useAppUpdate = parseUseAppUpdate(content);

  return {
    'className': className,
    'appName': appName,
    'binaryName': binaryName,
    'securitiesCode': securitiesCode,
    'securitiesName': securitiesName,
    'bundleId': bundleId,
    'innoSetupAppId': innoSetupAppId,
    'appcastUrl': appcastUrl,
    'appVersion': appVersion,
    'useAppUpdate': useAppUpdate ? 'true' : 'false',
  };
}

void _applyBrand(String brandId) {
  final configFile = File('lib/app_config/configs/${brandId}_config.dart');
  if (!configFile.existsSync()) {
    print("❌ Config file 'lib/app_config/configs/${brandId}_config.dart' does not exist.");
    _listAvailableBrands();
    exit(1);
  }

  final info = _parseBrandConfig(configFile);
  final className = info['className']!;
  final appName = info['appName']!;
  final binaryName = info['binaryName']!;
  final securitiesName = info['securitiesName']!;
  final appVersion = info['appVersion'] ?? '2.0.12+13';

  print('\n🚀 Applying brand: $brandId ($appName - $securitiesName)...');

  // 1. Update lib/app_config/active_brand_config.g.dart
  final activeConfigFile = File('lib/app_config/active_brand_config.g.dart');
  activeConfigFile.writeAsStringSync('''// GENERATED FILE - DO NOT EDIT MANUALLY
// Generated by: app_config apply $brandId
import 'brand_config.dart';
import 'configs/${brandId}_config.dart';

final BrandConfig activeBrandConfig = $className();
''');
  print('  ✓ Updated lib/app_config/active_brand_config.g.dart -> $className()');

  // 2. Update .current_brand
  File('.current_brand').writeAsStringSync(brandId);

  // 3. Update windows/CMakeLists.txt
  final cmakeFile = File('windows/CMakeLists.txt');
  if (cmakeFile.existsSync()) {
    var cmakeContent = cmakeFile.readAsStringSync();
    cmakeContent = cmakeContent.replaceAll(
      RegExp(r'set\(BINARY_NAME\s*"[^"]*"\)'),
      'set(BINARY_NAME "$binaryName")',
    );
    cmakeFile.writeAsStringSync(cmakeContent);
    print('  ✓ Updated windows/CMakeLists.txt -> BINARY_NAME = "$binaryName"');

    final cmakeCache = File('build/windows/x64/CMakeCache.txt');
    if (cmakeCache.existsSync()) {
      final cacheContent = cmakeCache.readAsStringSync();
      if (!cacheContent.contains('<TARGET_FILE_DIR:$binaryName>')) {
        final buildWindowsDir = Directory('build/windows');
        if (buildWindowsDir.existsSync()) {
          try {
            buildWindowsDir.deleteSync(recursive: true);
            print('  ✓ Purged stale build/windows CMake cache for target "$binaryName"');
          } catch (_) {
            print('  ⚠ Note: build/windows locked by active process; skipping purge.');
          }
        }
      }
    }
  }

  // 4. Update windows/runner/Runner.rc
  final rcFile = File('windows/runner/Runner.rc');
  if (rcFile.existsSync()) {
    var rcContent = rcFile.readAsStringSync();
    final year = DateTime.now().year;
    rcContent = rcContent.replaceAll(
      RegExp(r'VALUE\s+"CompanyName",\s*"[^"]*"\s*"\\0"'),
      'VALUE "CompanyName", "$securitiesName" "\\0"',
    );
    rcContent = rcContent.replaceAll(
      RegExp(r'VALUE\s+"FileDescription",\s*"[^"]*"\s*"\\0"'),
      'VALUE "FileDescription", "$appName" "\\0"',
    );
    rcContent = rcContent.replaceAll(
      RegExp(r'VALUE\s+"InternalName",\s*"[^"]*"\s*"\\0"'),
      'VALUE "InternalName", "$binaryName" "\\0"',
    );
    rcContent = rcContent.replaceAll(
      RegExp(r'VALUE\s+"LegalCopyright",\s*"[^"]*"\s*"\\0"'),
      'VALUE "LegalCopyright", "Copyright (C) $year $securitiesName. All rights reserved." "\\0"',
    );
    rcContent = rcContent.replaceAll(
      RegExp(r'VALUE\s+"OriginalFilename",\s*"[^"]*"\s*"\\0"'),
      'VALUE "OriginalFilename", "$binaryName.exe" "\\0"',
    );
    rcContent = rcContent.replaceAll(
      RegExp(r'VALUE\s+"ProductName",\s*"[^"]*"\s*"\\0"'),
      'VALUE "ProductName", "$appName" "\\0"',
    );
    rcFile.writeAsStringSync(rcContent);
    print('  ✓ Updated windows/runner/Runner.rc metadata');
  }

  // 5. Update windows/runner/main.cpp window title
  final mainCppFile = File('windows/runner/main.cpp');
  if (mainCppFile.existsSync()) {
    var mainCppContent = mainCppFile.readAsStringSync();
    mainCppContent = mainCppContent.replaceAll(
      RegExp(r'window\.Create\(L"[^"]*",\s*origin,\s*size\)'),
      'window.Create(L"$appName", origin, size)',
    );
    mainCppFile.writeAsStringSync(mainCppContent);
    print('  ✓ Updated windows/runner/main.cpp window title -> "$appName"');
  }

  // 6. Sync or generate Windows app_icon.ico
  _syncOrGenerateWindowsIcon(brandId);

  // 7. Update pubspec.yaml version
  _updatePubspecVersion(appVersion);

  // 8. Sync branded visual assets (launcher_logo.png, login_illustration.png)
  final brandAssetsDir = Directory('app_config/brands/$brandId/assets');
  if (brandAssetsDir.existsSync()) {
    final targetImagesDir = Directory('assets/images');
    if (!targetImagesDir.existsSync()) {
      targetImagesDir.createSync(recursive: true);
    }
    for (final file in brandAssetsDir.listSync().whereType<File>()) {
      final filename = file.uri.pathSegments.last;
      file.copySync('${targetImagesDir.path}/$filename');
      print('  ✓ Synced assets/images/$filename from app_config/brands/$brandId/assets/');
    }
  }

  // 9. Sync per-brand ECDSA public key if present
  final brandPubKey = EcdsaSigner.brandPublicKeyFile(brandId);
  if (brandPubKey.existsSync()) {
    final destPubKey = EcdsaSigner.activePublicKeyAsset();
    destPubKey.parent.createSync(recursive: true);
    brandPubKey.copySync(destPubKey.path);
    print('  ✓ Synced assets/update/windows_update_pub.pem from app_config/brands/$brandId/update/');
  }

  print('\n✨ Brand "$brandId" applied successfully!');
  print('   App:     $appName');
  print('   Company: $securitiesName');
  print('   Version: $appVersion');
  print('   Binary:  $binaryName.exe\n');
}

void _updatePubspecVersion(String version) {
  final pubspecFile = File('pubspec.yaml');
  if (pubspecFile.existsSync()) {
    var pubspecContent = pubspecFile.readAsStringSync();
    pubspecContent = pubspecContent.replaceFirst(
      RegExp(r'^version:\s*.*$', multiLine: true),
      'version: $version',
    );
    pubspecFile.writeAsStringSync(pubspecContent);
    print('  ✓ Updated pubspec.yaml version -> $version');
  }
}

void _syncOrGenerateWindowsIcon(String brandId) {
  final destIco = File('windows/runner/resources/app_icon.ico');
  final customIco = File('app_config/brands/$brandId/app_icon.ico');
  final alternateIco = File('app_config/brands/$brandId/icon.ico');
  final explicitIco = customIco.existsSync()
      ? customIco
      : (alternateIco.existsSync() ? alternateIco : null);

  if (explicitIco != null) {
    explicitIco.copySync(destIco.path);
    print('  ✓ Synced Windows icon from ${explicitIco.path}');
    return;
  }

  final iconFile = File('app_config/brands/$brandId/icon.png');
  if (!iconFile.existsSync()) return;

  try {
    final master = img.decodeImage(iconFile.readAsBytesSync());
    if (master == null) return;
    final win16 = img.copyResize(
      master,
      width: 16,
      height: 16,
      interpolation: img.Interpolation.linear,
    );
    final win32 = img.copyResize(
      master,
      width: 32,
      height: 32,
      interpolation: img.Interpolation.linear,
    );
    final win48 = img.copyResize(
      master,
      width: 48,
      height: 48,
      interpolation: img.Interpolation.linear,
    );
    final win256 = img.copyResize(
      master,
      width: 256,
      height: 256,
      interpolation: img.Interpolation.linear,
    );
    final icoBytes = img.IcoEncoder().encodeImages([win16, win32, win48, win256]);
    destIco.writeAsBytesSync(icoBytes);
    print('  ✓ Auto-generated Windows multi-res app_icon.ico from icon.png');
  } catch (e) {
    print('  ⚠️ Failed to auto-generate app_icon.ico from icon.png: $e');
  }
}

// =============================================================================
// Git Brand Integrity Guard
// =============================================================================

void _checkCommit() {
  final currentBrand = _getCurrentBrand();
  if (currentBrand == canonicalBrand) {
    return;
  }

  final result = Process.runSync('git', ['diff', '--cached', '--name-only']);
  if (result.exitCode != 0) return;

  final stagedFiles = (result.stdout as String)
      .split('\n')
      .map((s) => s.trim().replaceAll(r'\', '/'))
      .where((s) => s.isNotEmpty)
      .toList();

  final conflictingFiles = stagedFiles
      .where((file) => brandSensitiveFiles.contains(file))
      .toList();

  if (conflictingFiles.isNotEmpty) {
    print('');
    print('================================================================');
    print('❌ GIT COMMIT BLOCKED: Brand Integrity Guard');
    print('================================================================');
    print("Currently active brand: '$currentBrand' (non-canonical)");
    print('');
    print('The following native/brand-sensitive files are staged for commit:');
    for (final f in conflictingFiles) {
      print('  • $f');
    }
    print('');
    print('Committing these files will contaminate the repository with');
    print("brand '$currentBrand' configuration and assets.");
    print('');
    print('👉 Solution:');
    print('   1. Reset to canonical base brand before committing:');
    print('      app_config reset');
    print('   2. Then run:');
    print('      git commit');
    print('================================================================\n');
    exit(1);
  }
}

void _ensureHooksInstalled() {
  try {
    final check = Process.runSync('git', ['config', '--get', 'core.hooksPath']);
    final currentPath = (check.stdout as String).trim();
    if (currentPath != '.githooks') {
      Process.runSync('git', ['config', 'core.hooksPath', '.githooks']);
    }

    final hookFile = File('.githooks/pre-commit');
    const hookScript = '''#!/bin/sh
dart app_config/app_config.dart check-commit
exit \$?
''';
    if (!hookFile.existsSync() || hookFile.readAsStringSync() != hookScript) {
      hookFile.parent.createSync(recursive: true);
      hookFile.writeAsStringSync(hookScript);
    }
  } catch (_) {}
}

void _installHooks() {
  _ensureHooksInstalled();
  print('✅ Git pre-commit hook installed successfully (.githooks/pre-commit)!');
  print('   core.hooksPath set to .githooks');
}

// =============================================================================
// Brand Validation
// =============================================================================

void _validateBrands(String? filterBrand) {
  print('''
======================================================
  CS Admin Brand Validation Suite
======================================================''');

  final validator = BrandValidator();
  final allBrands = validator.discoverBrandIds();

  if (allBrands.isEmpty) {
    print('❌ No brand configurations found.');
    exit(1);
  }

  final brandsToValidate = filterBrand != null
      ? allBrands.where((b) => b.toLowerCase() == filterBrand.toLowerCase()).toList()
      : allBrands;

  if (filterBrand != null && brandsToValidate.isEmpty) {
    print("❌ Brand '$filterBrand' not found.");
    print('Available brands: ${allBrands.join(', ')}');
    exit(1);
  }

  print('Checking ${brandsToValidate.length} brand configuration(s)...\n');

  int totalPassed = 0;
  int totalWarnings = 0;
  int totalErrors = 0;
  bool allSucceeded = true;

  for (final brandId in brandsToValidate) {
    final report = validator.validateBrand(brandId);
    final tag = brandId == canonicalBrand ? ' (Canonical Default)' : '';

    print('▶ Brand: $brandId$tag');
    for (final pass in report.passed) {
      print('  ✓ $pass');
    }
    for (final warn in report.warnings) {
      print('  ⚠️ WARNING: $warn');
    }
    for (final err in report.errors) {
      print('  ❌ ERROR: $err');
    }

    totalPassed += report.passed.length;
    totalWarnings += report.warnings.length;
    totalErrors += report.errors.length;

    if (!report.isSuccess) {
      allSucceeded = false;
      print('  👉 Result: FAIL (${report.errors.length} error(s))\n');
    } else if (report.warnings.isNotEmpty) {
      print('  👉 Result: PASS with ${report.warnings.length} warning(s)\n');
    } else {
      print('  👉 Result: PASS (all ${report.passed.length} checks passed)\n');
    }
  }

  print('======================================================');
  if (allSucceeded) {
    print('✨ VALIDATION SUCCESSFUL');
    print('   Brands checked: ${brandsToValidate.length}');
    print('   Passed: $totalPassed | Warnings: $totalWarnings | Errors: $totalErrors');
  } else {
    print('❌ VALIDATION FAILED');
    print('   Brands checked: ${brandsToValidate.length}');
    print('   Passed: $totalPassed | Warnings: $totalWarnings | Errors: $totalErrors');
    exit(1);
  }
}

// =============================================================================
// ECDSA Key Management Command
// =============================================================================

void _handleKeysCommand(List<String> subArgs) {
  final action = subArgs.isEmpty ? 'status' : subArgs[0].toLowerCase();
  String? brandArg;
  String? keyOverride;
  String? opensslOverride;
  bool asJson = false;
  bool force = false;

  for (int i = subArgs.isEmpty ? 0 : 1; i < subArgs.length; i++) {
    final arg = subArgs[i];
    if ((arg == '--brand' || arg == '-b') && i + 1 < subArgs.length) {
      brandArg = subArgs[++i].toLowerCase();
    } else if (arg.startsWith('--brand=')) {
      brandArg = arg.substring('--brand='.length).toLowerCase();
    } else if (arg == '--key' && i + 1 < subArgs.length) {
      keyOverride = subArgs[++i];
    } else if (arg == '--openssl' && i + 1 < subArgs.length) {
      opensslOverride = subArgs[++i];
    } else if (arg == '--json') {
      asJson = true;
    } else if (arg == '--force') {
      force = true;
    } else if (!arg.startsWith('-') && brandArg == null) {
      brandArg = arg.toLowerCase();
    }
  }

  final brandId = brandArg ?? _getCurrentBrand();

  switch (action) {
    case 'status':
    case 'info':
      final status = EcdsaSigner.inspect(
        brandId,
        privateKeyOverride: keyOverride,
        opensslOverride: opensslOverride,
      );
      if (asJson) {
        print(jsonEncode(status.toJson()));
        return;
      }
      print('🔐 ECDSA P-256 Update Keys for [$brandId]:');
      print('   OpenSSL:     ${status.opensslPath ?? 'NOT FOUND'}');
      print(
        '   Private Key: ${status.hasPrivateKey ? 'FOUND' : 'MISSING'} '
        '(${status.privateKeyPath}${status.usesSharedPrivateKey ? ' [shared fallback]' : ''})',
      );
      print(
        '   Public Key:  ${status.hasPublicKey ? 'FOUND' : 'MISSING'} '
        '(${status.publicKeyPath}${status.usesSharedPublicKey ? ' [shared fallback]' : ''})',
      );
      print('   Ready:       ${status.readyToSign ? 'YES' : 'NO'}');
      break;

    case 'generate':
    case 'gen':
      try {
        final isActive = brandId == _getCurrentBrand();
        final generated = EcdsaSigner.generateBrandKeys(
          brandId,
          force: force,
          syncActiveAsset: isActive,
          opensslOverride: opensslOverride,
        );
        print('✅ Generated ECDSA P-256 keypair for [$brandId]:');
        print('   Private Key: ${generated.privateKey.path}  (BACK UP NOW; never commit)');
        print('   Public Key:  ${generated.publicKey.path}  (safe to commit)');
        if (isActive) {
          print('   Active Asset: assets/update/windows_update_pub.pem updated.');
        }
      } catch (e) {
        print('❌ Failed to generate ECDSA keys: $e');
        exit(1);
      }
      break;

    default:
      print('❌ Unknown keys subcommand: $action');
      print('Usage: app_config keys [status|generate] [--brand <id>] [--force] [--json]');
      exit(1);
  }
}

// =============================================================================
// Windows Release & Packaging Pipeline
// =============================================================================

class _AppcastReleasePlan {
  final AppVersionSpec targetSpec;
  final String urgency;
  final String? below;
  final List<String> notes;
  final String? baseUrl;

  const _AppcastReleasePlan({
    required this.targetSpec,
    required this.urgency,
    required this.notes,
    this.below,
    this.baseUrl,
  });
}

Future<void> _handleReleaseCommand(List<String> argsList) async {
  String? targetBrand;
  bool skipBuild = false;
  bool makeInstaller = false;
  bool makeZip = false;
  bool makeAppcast = false;
  bool isCompleteMode = false;
  bool hasExplicitModeFlag = false;
  bool openFolder = false;
  bool clean = false;
  bool assumeYes = false;
  bool allowUnsigned = false;

  String? bumpArg;
  String? urgencyArg;
  String? versionArg;
  String? belowArg;
  String? notesArg;
  String? notesFileArg;
  String? baseUrlArg;
  String? keyOverride;
  String? opensslOverride;
  String? dllDirOverride;

  void consumeAppcastTokens(String raw) {
    for (final token in raw.split(RegExp(r'[:,]'))) {
      final t = token.trim();
      if (t.isEmpty) continue;
      if (ReleaseManager.isBumpToken(t)) {
        bumpArg = ReleaseManager.normalizeBumpType(t);
      } else if (ReleaseManager.isUrgencyToken(t)) {
        urgencyArg = ReleaseManager.normalizeUrgency(t);
      } else if (AppVersionSpec.tryParse(t) != null) {
        versionArg = AppVersionSpec.parse(t).fullVersion;
      }
    }
  }

  bool isAppcastShorthandToken(String token) {
    if (token.startsWith('-')) return false;
    final parts = token
        .split(RegExp(r'[:,]'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return false;
    return parts.every(
      (part) =>
          ReleaseManager.isBumpToken(part) ||
          ReleaseManager.isUrgencyToken(part) ||
          AppVersionSpec.tryParse(part) != null,
    );
  }

  for (int i = 0; i < argsList.length; i++) {
    final arg = argsList[i];
    final lower = arg.toLowerCase();

    if (lower == 'windows' || lower == 'win') {
      continue;
    } else if (arg == '--complete' || arg == '-c' || arg == '--all') {
      isCompleteMode = true;
      hasExplicitModeFlag = true;
      int consumed = 0;
      while (consumed < 2 &&
          i + 1 < argsList.length &&
          isAppcastShorthandToken(argsList[i + 1])) {
        consumeAppcastTokens(argsList[++i]);
        consumed++;
      }
    } else if (arg == '--appcast' || arg == '-a') {
      makeAppcast = true;
      hasExplicitModeFlag = true;
      int consumed = 0;
      while (consumed < 2 &&
          i + 1 < argsList.length &&
          isAppcastShorthandToken(argsList[i + 1])) {
        consumeAppcastTokens(argsList[++i]);
        consumed++;
      }
    } else if (arg.startsWith('--appcast=')) {
      makeAppcast = true;
      hasExplicitModeFlag = true;
      consumeAppcastTokens(arg.substring('--appcast='.length));
    } else if (arg == '--installer' || arg == '-i') {
      makeInstaller = true;
      hasExplicitModeFlag = true;
    } else if (arg == '--zip' || arg == '-z') {
      makeZip = true;
      hasExplicitModeFlag = true;
    } else if (arg == '--no-installer') {
      makeInstaller = false;
      hasExplicitModeFlag = true;
    } else if (arg == '--no-zip') {
      makeZip = false;
      hasExplicitModeFlag = true;
    } else if (arg == '--skip-build' || arg == '--no-build') {
      skipBuild = true;
      hasExplicitModeFlag = true;
    } else if (arg == '--open' || arg == '-o') {
      openFolder = true;
    } else if (arg == '--clean') {
      clean = true;
    } else if (arg == '--yes' || arg == '-y') {
      assumeYes = true;
    } else if (arg == '--allow-unsigned') {
      allowUnsigned = true;
    } else if (arg == '--bump' && i + 1 < argsList.length) {
      bumpArg = ReleaseManager.normalizeBumpType(argsList[++i]);
    } else if (arg.startsWith('--bump=')) {
      bumpArg = ReleaseManager.normalizeBumpType(
        arg.substring('--bump='.length),
      );
    } else if ((arg == '--update-type' || arg == '--urgency') &&
        i + 1 < argsList.length) {
      urgencyArg = ReleaseManager.normalizeUrgency(argsList[++i]);
    } else if (arg.startsWith('--update-type=')) {
      urgencyArg = ReleaseManager.normalizeUrgency(
        arg.substring('--update-type='.length),
      );
    } else if (arg.startsWith('--urgency=')) {
      urgencyArg = ReleaseManager.normalizeUrgency(
        arg.substring('--urgency='.length),
      );
    } else if (arg == '--version' && i + 1 < argsList.length) {
      versionArg = AppVersionSpec.parse(argsList[++i]).fullVersion;
    } else if (arg.startsWith('--version=')) {
      versionArg = AppVersionSpec.parse(
        arg.substring('--version='.length),
      ).fullVersion;
    } else if (arg == '--below' && i + 1 < argsList.length) {
      belowArg = argsList[++i].trim();
    } else if (arg.startsWith('--below=')) {
      belowArg = arg.substring('--below='.length).trim();
    } else if (arg == '--notes' && i + 1 < argsList.length) {
      notesArg = argsList[++i];
    } else if (arg.startsWith('--notes=')) {
      notesArg = arg.substring('--notes='.length);
    } else if (arg == '--notes-file' && i + 1 < argsList.length) {
      notesFileArg = argsList[++i];
    } else if (arg.startsWith('--notes-file=')) {
      notesFileArg = arg.substring('--notes-file='.length);
    } else if (arg == '--base-url' && i + 1 < argsList.length) {
      baseUrlArg = argsList[++i].trim();
    } else if (arg.startsWith('--base-url=')) {
      baseUrlArg = arg.substring('--base-url='.length).trim();
    } else if (arg == '--key' && i + 1 < argsList.length) {
      keyOverride = argsList[++i];
    } else if (arg.startsWith('--key=')) {
      keyOverride = arg.substring('--key='.length);
    } else if (arg == '--openssl' && i + 1 < argsList.length) {
      opensslOverride = argsList[++i];
    } else if (arg.startsWith('--openssl=')) {
      opensslOverride = arg.substring('--openssl='.length);
    } else if (arg == '--dll-dir' && i + 1 < argsList.length) {
      dllDirOverride = argsList[++i];
    } else if (arg.startsWith('--dll-dir=')) {
      dllDirOverride = arg.substring('--dll-dir='.length);
    } else if ((arg == '--brand' || arg == '-b') && i + 1 < argsList.length) {
      targetBrand = argsList[++i].toLowerCase();
    } else if (arg.startsWith('--brand=')) {
      targetBrand = arg.substring('--brand='.length).toLowerCase();
    } else if (makeAppcast && isAppcastShorthandToken(arg)) {
      consumeAppcastTokens(arg);
    } else if (!arg.startsWith('-')) {
      targetBrand = arg.toLowerCase();
    }
  }

  final brand = targetBrand ?? _getCurrentBrand();
  final configFile = File('lib/app_config/configs/${brand}_config.dart');
  if (!configFile.existsSync()) {
    print("❌ Config file '${configFile.path}' does not exist.");
    _listAvailableBrands();
    exit(1);
  }
  final brandInfo = _parseBrandConfig(configFile);
  final bool isInteractive = _hasInteractiveStdin() && !assumeYes;
  final bool useAppUpdate = brandInfo['useAppUpdate'] == 'true';

  if (!hasExplicitModeFlag && isInteractive) {
    final modeSelection = _promptReleaseMode(
      brandId: brand,
      useAppUpdate: useAppUpdate,
    );
    skipBuild = modeSelection.skipBuild;
    makeInstaller = modeSelection.makeInstaller;
    makeZip = modeSelection.makeZip;
    makeAppcast = modeSelection.makeAppcast;
    isCompleteMode = modeSelection.isComplete;
  }

  if (isCompleteMode) {
    final steps = completePipelineSteps(useAppUpdate: useAppUpdate);
    makeInstaller = makeInstaller || steps.makeInstaller;
    makeZip = makeZip || steps.makeZip;
    makeAppcast = makeAppcast || steps.makeAppcast;
  }

  _AppcastReleasePlan? appcastPlan;
  if (makeAppcast) {
    appcastPlan = _resolveAppcastPlan(
      brandId: brand,
      appName: brandInfo['appName']!,
      bumpArg: bumpArg,
      urgencyArg: urgencyArg,
      versionArg: versionArg,
      belowArg: belowArg,
      notesArg: notesArg,
      notesFileArg: notesFileArg,
      baseUrlArg: baseUrlArg,
      isInteractive: isInteractive,
    );
  }

  final String targetVersion =
      appcastPlan?.targetSpec.fullVersion ?? brandInfo['appVersion']!;

  print('======================================================');
  print('📦 CS Admin Windows Release & Packaging Pipeline');
  print(
    '🎯 Target Brand   : ${brand.toUpperCase()} '
    '${targetBrand == null ? '(active brand)' : '(explicit override)'}',
  );
  print('🏢 Securities     : ${brandInfo['securitiesName']}');
  print('🏷️ Target Version : $targetVersion');
  if (skipBuild) print('⏭️ Build Step     : Skipped (--skip-build)');
  if (makeInstaller) print('📦 Inno Setup     : Enabled');
  if (makeZip) print('🗜️ Portable ZIP   : Enabled');
  if (makeAppcast && appcastPlan != null) {
    print(
      '📡 Appcast        : Enabled (${appcastPlan.urgency}'
      '${appcastPlan.below != null ? ', below ${appcastPlan.below}' : ''})'
      '${allowUnsigned ? ' [UNSIGNED]' : ' [ECDSA P-256]'}',
    );
  }
  print('======================================================\n');

  _applyBrand(brand);

  final String previousPubspecVersion = _getFullPubspecVersion();
  final bool bumpedPubspecVersion =
      appcastPlan != null && targetVersion != previousPubspecVersion;
  if (bumpedPubspecVersion) {
    _updatePubspecVersion(targetVersion);
  }

  try {
    await _releaseWindows(
      brandId: brand,
      skipBuild: skipBuild,
      makeInstaller: makeInstaller,
      makeZip: makeZip,
      appcastPlan: appcastPlan,
      openFolder: openFolder,
      clean: clean,
      keyOverride: keyOverride,
      opensslOverride: opensslOverride,
      dllDirOverride: dllDirOverride,
      allowUnsigned: allowUnsigned,
    );
  } catch (e) {
    if (bumpedPubspecVersion) {
      print('↩️ Restoring pubspec.yaml version back to $previousPubspecVersion...');
      _updatePubspecVersion(previousPubspecVersion);
    }
    print('❌ Release pipeline failed: $e');
    exit(1);
  }
}

bool _hasInteractiveStdin() {
  try {
    if (!stdin.hasTerminal) return false;
    stdin.lineMode;
    return true;
  } on StdinException {
    return false;
  } catch (_) {
    return false;
  }
}

({
  bool skipBuild,
  bool makeInstaller,
  bool makeZip,
  bool makeAppcast,
  bool isComplete,
})
_promptReleaseMode({
  required String brandId,
  required bool useAppUpdate,
}) {
  print('\n📦 Select Windows release mode for ${brandId.toUpperCase()}:');
  print('   [1] Standard  (Build + DLLs -> release/$brandId/windows/app/)');
  print('   [2] Appcast   (Build + DLLs + ECDSA-signed Appcast ZIP & appcast.xml)');
  print(
    useAppUpdate
        ? '   [3] Complete  (Build + Setup.exe + ECDSA-signed Appcast ZIP & appcast.xml)'
        : '   [3] Complete  (Build + Setup.exe + portable ZIP; updates disabled)',
  );
  print('   [4] Custom    (Pick individual steps)');
  stdout.write('   Choose [1-4] (default ${useAppUpdate ? 2 : 3}): ');
  final input = (stdin.readLineSync() ?? '').trim().toLowerCase();
  final effective = input.isEmpty ? (useAppUpdate ? '2' : '3') : input;
  switch (effective) {
    case '1':
    case 'standard':
      return (
        skipBuild: false,
        makeInstaller: false,
        makeZip: false,
        makeAppcast: false,
        isComplete: false,
      );
    case '3':
    case 'complete':
      return (
        skipBuild: false,
        makeInstaller: false,
        makeZip: false,
        makeAppcast: false,
        isComplete: true,
      );
    case '4':
    case 'custom':
      bool askYn(String label, {bool defaultVal = false}) {
        stdout.write('   $label [${defaultVal ? 'Y/n' : 'y/N'}]: ');
        final ans = (stdin.readLineSync() ?? '').trim().toLowerCase();
        if (ans.isEmpty) return defaultVal;
        return ans == 'y' || ans == 'yes';
      }
      return (
        skipBuild: askYn('Skip Flutter build (--skip-build)?'),
        makeInstaller: askYn('Compile Inno Setup installer (--installer)?'),
        makeZip: askYn('Create portable ZIP archive (--zip)?'),
        makeAppcast: askYn(
          'Generate Appcast ZIP & appcast.xml (--appcast)?',
          defaultVal: useAppUpdate,
        ),
        isComplete: false,
      );
    case '2':
    case 'appcast':
    default:
      return (
        skipBuild: false,
        makeInstaller: false,
        makeZip: false,
        makeAppcast: true,
        isComplete: false,
      );
  }
}

_AppcastReleasePlan _resolveAppcastPlan({
  required String brandId,
  required String appName,
  required bool isInteractive,
  String? bumpArg,
  String? urgencyArg,
  String? versionArg,
  String? belowArg,
  String? notesArg,
  String? notesFileArg,
  String? baseUrlArg,
}) {
  final history = ReleaseManager.load(brandId);
  final currentSpec = history.latestVersionSpec;

  AppVersionSpec targetSpec;
  if (versionArg != null) {
    targetSpec = AppVersionSpec.parse(versionArg);
  } else if (bumpArg != null) {
    targetSpec = currentSpec.bump(bumpArg);
  } else if (isInteractive) {
    print('\n🏷️  Version bump for $appName [$brandId] (current: ${currentSpec.fullVersion}):');
    print('   [1] none     -> ${currentSpec.bump('none').fullVersion}  (keep current version)');
    print('   [2] revision -> ${currentSpec.bump('revision').fullVersion}  (increment build number only)');
    print('   [3] patch    -> ${currentSpec.bump('patch').fullVersion}  (bug fix / hotfix)');
    print('   [4] minor    -> ${currentSpec.bump('minor').fullVersion}  (new features)');
    print('   [5] major    -> ${currentSpec.bump('major').fullVersion}  (major release)');
    print('   [6] custom   -> enter x.y.z+n manually');
    stdout.write('   Choose [1-6] (default 3): ');
    final choice = (stdin.readLineSync() ?? '').trim().toLowerCase();
    targetSpec = switch (choice) {
      '1' || 'none' => currentSpec.bump('none'),
      '2' || 'revision' || 'rev' => currentSpec.bump('revision'),
      '4' || 'minor' => currentSpec.bump('minor'),
      '5' || 'major' => currentSpec.bump('major'),
      '6' || 'custom' => _promptCustomVersion(currentSpec),
      _ => currentSpec.bump('patch'),
    };
  } else {
    targetSpec = currentSpec;
  }

  if (targetSpec.compareTo(currentSpec) < 0) {
    throw Exception(
      'Target version ${targetSpec.fullVersion} cannot be older than current version ${currentSpec.fullVersion}.',
    );
  }

  final existingEntry = history.findByVersion(targetSpec.fullVersion);

  String urgency;
  String? below = belowArg;
  if (urgencyArg != null) {
    urgency = ReleaseManager.normalizeUrgency(urgencyArg);
  } else if (isInteractive) {
    final defaultUrgency = existingEntry?.urgency ?? 'normal';
    final defaultIdx = switch (defaultUrgency) {
      'critical' => 2,
      'forced' => 3,
      _ => 1,
    };
    print('\n🚨 Update urgency:');
    print('   [1] normal   (optional update, user can skip or remind later)');
    print('   [2] critical (important update, cannot be skipped)');
    print('   [3] forced   (required update, blocks app until installed)');
    stdout.write('   Choose [1-3] (default $defaultIdx): ');
    final choice = (stdin.readLineSync() ?? '').trim().toLowerCase();
    urgency = switch (choice) {
      '1' || 'normal' => 'normal',
      '2' || 'critical' || 'important' => 'critical',
      '3' || 'forced' || 'force' => 'forced',
      '' => defaultUrgency,
      _ => defaultUrgency,
    };
    if ((urgency == 'critical' || urgency == 'forced') && below == null) {
      stdout.write(
        '   Apply only below version (Enter for all older versions): ',
      );
      final belowInput = (stdin.readLineSync() ?? '').trim();
      if (belowInput.isNotEmpty) {
        below = AppVersionSpec.parse(belowInput).fullVersion;
      }
    }
  } else {
    urgency = existingEntry?.urgency ?? 'normal';
  }

  if (!ReleaseManager.validUrgencies.contains(urgency)) {
    throw Exception(
      "Invalid update urgency '$urgency'. Expected: normal, critical, forced.",
    );
  }
  if (below != null && below.isNotEmpty) {
    below = AppVersionSpec.parse(below).fullVersion;
  }

  List<String> notes;
  if (notesArg != null && notesArg.trim().isNotEmpty) {
    notes = ReleaseManager.parseNotesText(notesArg);
  } else if (notesFileArg != null && notesFileArg.trim().isNotEmpty) {
    final nf = File(notesFileArg);
    if (!nf.existsSync()) {
      throw Exception('Notes file not found: $notesFileArg');
    }
    notes = ReleaseManager.parseNotesText(nf.readAsStringSync());
  } else if (isInteractive) {
    notes = _promptReleaseNotesInEditor(
      brandId: brandId,
      appName: appName,
      version: targetSpec.fullVersion,
      existingNotes: existingEntry?.notes ?? const [],
    );
  } else {
    notes = existingEntry?.notes ?? const ['Maintenance and stability improvements'];
  }

  if (notes.isEmpty) {
    notes = existingEntry?.notes ?? const ['Maintenance and stability improvements'];
  }

  return _AppcastReleasePlan(
    targetSpec: targetSpec,
    urgency: urgency,
    below: below,
    notes: notes,
    baseUrl: baseUrlArg,
  );
}

AppVersionSpec _promptCustomVersion(AppVersionSpec currentSpec) {
  while (true) {
    stdout.write(
      '   Enter SemVer version (x.y.z+n, >= ${currentSpec.fullVersion}): ',
    );
    final raw = (stdin.readLineSync() ?? '').trim();
    final parsed = AppVersionSpec.tryParse(raw);
    if (parsed == null) {
      print("   ⚠️ Invalid format. Example: '${currentSpec.bump('patch').fullVersion}'");
      continue;
    }
    if (parsed.compareTo(currentSpec) < 0) {
      print('   ⚠️ Version cannot be lower than ${currentSpec.fullVersion}.');
      continue;
    }
    return parsed;
  }
}

List<String> _promptReleaseNotesInEditor({
  required String brandId,
  required String appName,
  required String version,
  required List<String> existingNotes,
}) {
  final tempFile = File(
    '${Directory.systemTemp.path}${Platform.pathSeparator}csadmin_release_notes_${brandId}_${DateTime.now().millisecondsSinceEpoch}.txt',
  );
  final sb = StringBuffer()
    ..writeln('# Release Notes for $appName [$brandId] $version')
    ..writeln('# Write one change per line (lines starting with # are ignored).')
    ..writeln('# Save this file, then press Enter in the terminal to continue.');
  if (existingNotes.isNotEmpty) {
    for (final note in existingNotes) {
      sb.writeln('- $note');
    }
  } else {
    sb.writeln('- ');
  }
  tempFile.writeAsStringSync(sb.toString());

  print('\n📝 Opening Notepad for release notes...');
  try {
    if (Platform.isWindows) {
      Process.start(
        'notepad.exe',
        [tempFile.path],
        mode: ProcessStartMode.detached,
      );
      stdout.write('   Edit & SAVE release notes in Notepad, then press Enter: ');
      stdin.readLineSync();
    } else {
      final editor = Platform.environment['EDITOR'] ?? 'vi';
      Process.runSync(editor, [tempFile.path]);
    }
    final parsed = ReleaseManager.parseNotesText(tempFile.readAsStringSync());
    if (parsed.isNotEmpty) {
      print('  ✓ Captured ${parsed.length} release note item(s).');
    }
    return parsed;
  } finally {
    if (tempFile.existsSync()) {
      tempFile.deleteSync();
    }
  }
}

Future<void> _releaseWindows({
  required String brandId,
  required bool skipBuild,
  required bool makeInstaller,
  required bool makeZip,
  required _AppcastReleasePlan? appcastPlan,
  required bool openFolder,
  required bool clean,
  String? keyOverride,
  String? opensslOverride,
  String? dllDirOverride,
  bool allowUnsigned = false,
}) async {
  final configFile = File('lib/app_config/configs/${brandId}_config.dart');
  final info = _parseBrandConfig(configFile);
  final appName = info['appName']!;
  final binaryName = info['binaryName']!;
  final securitiesName = info['securitiesName']!;
  final innoSetupAppId = info['innoSetupAppId']!;

  // Fail fast before a long Flutter build if ECDSA keys are missing for Appcast
  if (appcastPlan != null && !allowUnsigned) {
    final keyStatus = EcdsaSigner.inspect(
      brandId,
      privateKeyOverride: keyOverride,
      opensslOverride: opensslOverride,
    );
    if (!keyStatus.readyToSign) {
      final problems = <String>[];
      if (keyStatus.opensslPath == null) {
        problems.add('OpenSSL executable not found');
      }
      if (!keyStatus.hasPrivateKey) {
        problems.add('ECDSA private key missing (${keyStatus.privateKeyPath})');
      }
      if (!keyStatus.hasPublicKey) {
        problems.add('ECDSA public key missing (${keyStatus.publicKeyPath})');
      }
      throw Exception(
        'Appcast ECDSA signing prerequisite failed:\n  - ${problems.join('\n  - ')}\n'
        'Run `app_config keys generate --brand $brandId` (or pass `--key <path>` / `--allow-unsigned`).',
      );
    }
  }

  final brandReleaseRoot = Directory('release/$brandId');
  final releaseOutDir = Directory('${brandReleaseRoot.path}/windows');
  final appDir = Directory('${releaseOutDir.path}/app');
  final installerDir = Directory('${releaseOutDir.path}/installer');
  final zipDir = Directory('${releaseOutDir.path}/zip');
  final appcastDir = Directory('${brandReleaseRoot.path}/appcast');
  final targetExe = File('${appDir.path}/$binaryName.exe');

  if (clean && releaseOutDir.existsSync()) {
    print('🧹 Cleaning Windows release directory: ${releaseOutDir.path}...');
    releaseOutDir.deleteSync(recursive: true);
  }

  if (!installerDir.existsSync()) installerDir.createSync(recursive: true);
  if (!zipDir.existsSync()) zipDir.createSync(recursive: true);

  final totalSteps =
      2 +
      (makeInstaller ? 1 : 0) +
      (makeZip ? 1 : 0) +
      (appcastPlan != null ? 1 : 0);
  int currentStep = 1;

  // 1. Flutter Build
  if (!skipBuild) {
    final flutterBuildCacheDir = Directory('.dart_tool/flutter_build');
    if (flutterBuildCacheDir.existsSync()) {
      try {
        flutterBuildCacheDir.deleteSync(recursive: true);
        print('  🧹 Cleared stale .dart_tool/flutter_build cache');
      } catch (_) {}
    }

    final staleReleaseDir = Directory('build/windows/x64/runner/Release');
    if (staleReleaseDir.existsSync()) {
      try {
        staleReleaseDir.deleteSync(recursive: true);
        print('  🧹 Cleaned previous build/windows/x64/runner/Release folder');
      } catch (_) {
        print('  ⚠ Could not remove existing Release folder (may be in use).');
      }
    }

    print(
      '\n🔨 Step $currentStep/$totalSteps: Building Flutter Windows release executable...',
    );
    final buildSpec =
        appcastPlan?.targetSpec ??
        AppVersionSpec.parse(_getFullPubspecVersion());
    final exitCode = await _runLiveProcess('flutter', [
      'build',
      'windows',
      '--release',
      '--build-name=${buildSpec.shortVersion}',
      '--build-number=${buildSpec.build}',
    ]);

    if (exitCode != 0) {
      throw Exception('Flutter build failed with exit code $exitCode');
    }
    print('  ✓ Flutter Windows build completed successfully.');
  } else {
    print(
      '\n⏭️ Step $currentStep/$totalSteps: Skipping build (--skip-build). Using existing build output.',
    );
  }
  currentStep++;

  // 2. Assemble release app package
  print(
    '\n📂 Step $currentStep/$totalSteps: Assembling release app package in ${appDir.path}...',
  );
  final flutterRunnerReleaseDir = Directory('build/windows/x64/runner/Release');
  if (!flutterRunnerReleaseDir.existsSync()) {
    throw Exception(
      "Build output directory '${flutterRunnerReleaseDir.path}' not found! Run without --skip-build first.",
    );
  }

  if (appDir.existsSync()) {
    appDir.deleteSync(recursive: true);
  }
  appDir.createSync(recursive: true);

  _copyDirectorySync(
    flutterRunnerReleaseDir,
    appDir,
    allowedTopLevelExe: '$binaryName.exe',
  );

  if (!targetExe.existsSync()) {
    throw Exception(
      "Expected executable '${targetExe.path}' not found in '${flutterRunnerReleaseDir.path}'. Run without --skip-build.",
    );
  }

  // Ensure runtime leftovers (csLog.csv, update.log, etc.) never ship
  for (final runtimeFile in _runtimeLeftoverFiles) {
    final f = File('${appDir.path}/$runtimeFile');
    if (f.existsSync()) {
      f.deleteSync();
      print('  🧹 Removed runtime leftover file: $runtimeFile');
    }
    final d = Directory('${appDir.path}/$runtimeFile');
    if (d.existsSync()) {
      d.deleteSync(recursive: true);
      print('  🧹 Removed runtime leftover directory: $runtimeFile');
    }
  }

  // Strip debug JIT snapshots & Visual Studio linker artifacts
  int strippedBytes = 0;
  final strippedFiles = <String>[];
  for (final debugAsset in const [
    'kernel_blob.bin',
    'isolate_snapshot_data',
    'vm_snapshot_data',
  ]) {
    final file = File('${appDir.path}/data/flutter_assets/$debugAsset');
    if (file.existsSync()) {
      strippedBytes += file.lengthSync();
      strippedFiles.add(debugAsset);
      file.deleteSync();
    }
  }
  const linkerExtensions = ['.lib', '.exp', '.pdb', '.ilk'];
  for (final entity in appDir.listSync().whereType<File>()) {
    final name = entity.uri.pathSegments.last;
    final lower = name.toLowerCase();
    if (linkerExtensions.any(lower.endsWith)) {
      strippedBytes += entity.lengthSync();
      strippedFiles.add(name);
      entity.deleteSync();
    }
  }
  if (strippedFiles.isNotEmpty) {
    final savedMb = (strippedBytes / (1024 * 1024)).toStringAsFixed(2);
    print(
      '  🧹 Stripped ${strippedFiles.length} debug/linker file(s) '
      '(saved $savedMb MB): ${strippedFiles.join(', ')}',
    );
  }

  // Copy VC++ runtime DLLs if present
  final dllSourceDir = Directory(
    dllDirOverride ?? 'app_config/release/windows/assets/dll',
  );
  if (dllSourceDir.existsSync()) {
    final dllFiles = dllSourceDir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.toLowerCase().endsWith('.dll'))
        .toList();
    for (final file in dllFiles) {
      final fileName = file.uri.pathSegments.last;
      file.copySync('${appDir.path}/$fileName');
    }
    if (dllFiles.isNotEmpty) {
      print(
        '  ✓ Bundled ${dllFiles.length} runtime DLL(s) from ${dllSourceDir.path}',
      );
    }
  }
  currentStep++;

  final now = DateTime.now();
  final dateFormatted =
      '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';

  // 3. Inno Setup Installer
  if (makeInstaller) {
    print(
      '\n📦 Step $currentStep/$totalSteps: Compiling Inno Setup Installer...',
    );

    final brandReleaseDir = Directory('app_config/brands/$brandId/release');
    if (brandReleaseDir.existsSync()) {
      for (final bmp in brandReleaseDir.listSync().whereType<File>()) {
        final name = bmp.uri.pathSegments.last;
        if (name.toLowerCase().endsWith('.bmp')) {
          bmp.copySync('${releaseOutDir.path}/$name');
        }
      }
    }

    final brandIco = File('app_config/brands/$brandId/app_icon.ico');
    final activeWindowsIco = File('windows/runner/resources/app_icon.ico');
    final srcIco = brandIco.existsSync()
        ? brandIco
        : (activeWindowsIco.existsSync() ? activeWindowsIco : null);
    if (srcIco != null) {
      srcIco.copySync('${releaseOutDir.path}/app_icon.ico');
    }

    final issFile = File('${releaseOutDir.path}/innoScript.iss');
    final issContent = _generateInnoScript(
      brandId: brandId,
      appName: appName,
      binaryName: binaryName,
      securitiesName: securitiesName,
      innoSetupAppId: innoSetupAppId,
      version: _getShortPubspecVersion(),
      sourcePath: releaseOutDir.path,
    );
    issFile.writeAsStringSync(issContent);
    print('  ✓ Generated ${issFile.path}');

    final isccExe = _resolveIsccPath();
    final isccExitCode = await _runLiveProcess(isccExe, [issFile.path]);
    if (isccExitCode == 0) {
      print('  ✓ Inno Setup compilation successful!');
      final safeBrand = brandId.toUpperCase();
      final defaultInstaller = File('${installerDir.path}/$appName-Setup.exe');
      final dateInstaller = File(
        '${installerDir.path}/CSAdmin-$safeBrand-Setup-$dateFormatted.exe',
      );
      if (defaultInstaller.existsSync()) {
        if (dateInstaller.existsSync()) dateInstaller.deleteSync();
        defaultInstaller.renameSync(dateInstaller.path);
        print('  ✓ Installer ready: ${dateInstaller.path}');
      }
    } else {
      throw Exception('Inno Setup compilation failed (exit $isccExitCode)');
    }
    currentStep++;
  }

  // 4. Portable ZIP archive
  if (makeZip) {
    print(
      '\n🗜️ Step $currentStep/$totalSteps: Creating portable ZIP archive...',
    );
    final zipFile = File(
      '${zipDir.path}/CSAdmin_${brandId.toUpperCase()}_WIN_$dateFormatted.zip',
    );
    await _createZipArchive(appDir, zipFile);
    print('  ✓ Portable ZIP created: ${zipFile.path}');
    currentStep++;
  }

  // 5. Appcast ZIP package + ECDSA P-256 signing + releases.json / CHANGELOG.md / appcast.xml
  if (appcastPlan != null) {
    print(
      '\n📡 Step $currentStep/$totalSteps: Packaging Windows Appcast release...',
    );
    final spec = appcastPlan.targetSpec;
    final versionDir = Directory('${appcastDir.path}/${spec.folderName}');
    if (!versionDir.existsSync()) {
      versionDir.createSync(recursive: true);
    }

    final zipFileName = 'CSAdmin-${spec.shortVersion}-win64.zip';
    final appcastZipFile = File('${versionDir.path}/$zipFileName');
    await _createZipArchive(appDir, appcastZipFile);

    final int byteLength = appcastZipFile.lengthSync();
    final String sha256Hex = ReleaseManager.computeFileSha256(appcastZipFile);
    final String relativeArtifactPath = '${spec.folderName}/$zipFileName';

    String? ecdsaSignature;
    if (!allowUnsigned) {
      ecdsaSignature = EcdsaSigner.signAndVerifyFile(
        appcastZipFile,
        brandId: brandId,
        privateKeyOverride: keyOverride,
        opensslOverride: opensslOverride,
      );
      print('  ✓ Signed & verified Appcast ZIP with ECDSA P-256');
    } else {
      print('  ⚠️ Skipping ECDSA signing (--allow-unsigned)');
    }

    final existingHistory = ReleaseManager.load(brandId);
    final updatedHistory = existingHistory.upsertWindowsRelease(
      version: spec.fullVersion,
      artifact: ReleaseArtifact(
        file: relativeArtifactPath,
        length: byteLength,
        sha256: sha256Hex,
        ecdsaSignature: ecdsaSignature,
      ),
      urgency: appcastPlan.urgency,
      below: appcastPlan.below,
      notes: appcastPlan.notes,
    );

    ReleaseManager.saveAndGenerate(
      history: updatedHistory,
      appName: appName,
      baseUrl: appcastPlan.baseUrl,
    );

    final brandXml = ReleaseManager.brandAppcastFile(brandId);
    final outputXml = File('${appcastDir.path}/appcast.xml');
    brandXml.copySync(outputXml.path);

    _verifyGeneratedAppcastXml(
      xmlFile: outputXml,
      expectedRelativeFile: relativeArtifactPath,
      expectedLength: byteLength,
      expectedSha256: sha256Hex,
      expectedEcdsaSignature: ecdsaSignature,
    );

    print('  ✓ Appcast ZIP: ${appcastZipFile.path} ($byteLength bytes)');
    print('  ✓ SHA-256:     $sha256Hex');
    print('  ✓ Updated:     app_config/brands/$brandId/releases.json');
    print('  ✓ Updated:     app_config/brands/$brandId/CHANGELOG.md');
    print('  ✓ Updated:     app_config/brands/$brandId/appcast.xml');
    print('  ✓ Ready:       ${outputXml.path}');
    currentStep++;
  }

  print('\n🎉 Windows release package for $appName [$brandId] complete!');
  print('   Directory: ${brandReleaseRoot.path}');

  if (openFolder && Platform.isWindows) {
    final winPath = brandReleaseRoot.absolute.path.replaceAll('/', r'\');
    print('📂 Opening release directory in Explorer: $winPath');
    Process.run('explorer.exe', [winPath]);
  }
}

void _verifyGeneratedAppcastXml({
  required File xmlFile,
  required String expectedRelativeFile,
  required int expectedLength,
  required String expectedSha256,
  String? expectedEcdsaSignature,
}) {
  final doc = XmlDocument.parse(xmlFile.readAsStringSync());
  final enclosures = doc.findAllElements('enclosure');
  for (final enc in enclosures) {
    final url = enc.getAttribute('url') ?? '';
    if (url.endsWith(expectedRelativeFile)) {
      final len = int.tryParse(enc.getAttribute('length') ?? '');
      final sha = enc.getAttribute('sparkle:sha256') ?? '';
      final sig = enc.getAttribute('sparkle:ecdsaSignature');
      if (len != expectedLength) {
        throw Exception(
          'Appcast verification failed: length mismatch ($len != $expectedLength)',
        );
      }
      if (sha.toLowerCase() != expectedSha256.toLowerCase()) {
        throw Exception('Appcast verification failed: SHA-256 mismatch');
      }
      if (expectedEcdsaSignature != null && sig != expectedEcdsaSignature) {
        throw Exception('Appcast verification failed: ECDSA signature mismatch');
      }
      return;
    }
  }
  throw Exception(
    'Appcast verification failed: enclosure for $expectedRelativeFile not found.',
  );
}

Future<void> _createZipArchive(Directory sourceDir, File destZip) async {
  destZip.parent.createSync(recursive: true);
  if (destZip.existsSync()) destZip.deleteSync();
  const script =
      r"$ErrorActionPreference = 'Stop'; "
      r'Add-Type -AssemblyName System.IO.Compression.FileSystem; '
      r'[System.IO.Compression.ZipFile]::CreateFromDirectory('
      r'$env:RELEASE_SOURCE, $env:RELEASE_ZIP, '
      r'[System.IO.Compression.CompressionLevel]::Optimal, $false)';
  final code = await _runLiveProcess(
    _resolvePowerShell(),
    [
      '-NoProfile',
      '-NonInteractive',
      '-ExecutionPolicy',
      'Bypass',
      '-Command',
      script,
    ],
    environment: {
      'RELEASE_SOURCE': sourceDir.absolute.path,
      'RELEASE_ZIP': destZip.absolute.path,
    },
  );
  if (code != 0 || !destZip.existsSync()) {
    throw Exception('Failed to create ZIP archive ${destZip.path} (exit $code)');
  }
}

String _generateInnoScript({
  required String brandId,
  required String appName,
  required String binaryName,
  required String securitiesName,
  required String innoSetupAppId,
  required String version,
  required String sourcePath,
}) {
  final bannerImage = File(
    'app_config/brands/$brandId/release/InnoSetupBannerImage.bmp',
  );
  final smallImage = File(
    'app_config/brands/$brandId/release/InnoSetupSmallImage.bmp',
  );

  final imageLines = <String>[];
  if (smallImage.existsSync()) {
    imageLines.add('WizardSmallImageFile=InnoSetupSmallImage.bmp');
  }
  if (bannerImage.existsSync()) {
    imageLines.add('WizardImageFile=InnoSetupBannerImage.bmp');
  }

  final windowsSourcePath =
      Directory(sourcePath).absolute.path.replaceAll('/', r'\');
  final setupIconPath = '$windowsSourcePath\\app_icon.ico';
  final hasIcon = File(setupIconPath).existsSync();

  return '''
; Inno Setup Script - Auto-generated by app_config release
#define MyAppName "$appName"
#define MyAppVersion "$version"
#define MyAppPublisher "$securitiesName"
#define MyAppExeName "$binaryName.exe"

[Setup]
AppId=$innoSetupAppId
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
DefaultDirName={autopf}\\{#MyAppName}
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
OutputDir=$windowsSourcePath\\installer
OutputBaseFilename={#MyAppName}-Setup
${hasIcon ? 'SetupIconFile=$setupIconPath' : '; No custom SetupIconFile'}
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
${imageLines.join('\n')}
MinVersion=10.0.10240

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "$windowsSourcePath\\app\\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\\{#MyAppName}"; Filename: "{app}\\{#MyAppExeName}"
Name: "{autodesktop}\\{#MyAppName}"; Filename: "{app}\\{#MyAppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\\{#MyAppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(MyAppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent
''';
}

// =============================================================================
// Process & File Helpers
// =============================================================================

String _getFullPubspecVersion() {
  final pubspec = File('pubspec.yaml');
  if (!pubspec.existsSync()) return '1.0.0+1';
  final match = RegExp(
    r'^version:\s*(\S+)',
    multiLine: true,
  ).firstMatch(pubspec.readAsStringSync());
  return match?.group(1)?.trim() ?? '1.0.0+1';
}

String _getShortPubspecVersion() {
  final full = _getFullPubspecVersion();
  return full.split('+').first;
}

String _resolvePowerShell() {
  for (final candidate in const ['powershell.exe', 'pwsh.exe', 'pwsh']) {
    try {
      final res = Process.runSync('where', [candidate]);
      if (res.exitCode == 0) return candidate;
    } catch (_) {}
  }
  return 'powershell.exe';
}

String _resolveIsccPath() {
  const candidates = [
    r'C:\Program Files (x86)\Inno Setup 6\ISCC.exe',
    r'C:\Program Files\Inno Setup 6\ISCC.exe',
    r'C:\Program Files (x86)\Inno Setup 5\ISCC.exe',
    r'C:\Program Files\Inno Setup 5\ISCC.exe',
  ];
  for (final path in candidates) {
    if (File(path).existsSync()) return path;
  }
  return 'ISCC.exe';
}

Future<int> _runLiveProcess(
  String executable,
  List<String> arguments, {
  Map<String, String>? environment,
}) async {
  final process = await Process.start(
    executable,
    arguments,
    runInShell: Platform.isWindows,
    environment: environment,
  );
  final stdoutSub = process.stdout.transform(utf8.decoder).listen(stdout.write);
  final stderrSub = process.stderr.transform(utf8.decoder).listen(stderr.write);
  final exitCode = await process.exitCode;
  await stdoutSub.cancel();
  await stderrSub.cancel();
  return exitCode;
}

void _copyDirectorySync(
  Directory source,
  Directory destination, {
  String? allowedTopLevelExe,
  bool isRoot = true,
}) {
  if (!destination.existsSync()) {
    destination.createSync(recursive: true);
  }
  for (final entity in source.listSync(followLinks: false)) {
    final name = entity.uri.pathSegments.where((s) => s.isNotEmpty).last;
    if (entity is Directory) {
      _copyDirectorySync(
        entity,
        Directory('${destination.path}${Platform.pathSeparator}$name'),
        isRoot: false,
      );
    } else if (entity is File) {
      if (isRoot &&
          allowedTopLevelExe != null &&
          name.toLowerCase().endsWith('.exe') &&
          name.toLowerCase() != allowedTopLevelExe.toLowerCase()) {
        continue;
      }
      entity.copySync('${destination.path}${Platform.pathSeparator}$name');
    }
  }
}
