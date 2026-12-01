// Windows release (pure Dart, no Flutter imports).
//
//   dart run tool/release.dart --home <WORKSPACE> [--step all|build|sign]
//       [--config config/prod.json] [--version 1.2.3+4]
//       [--base-url http://host:port/cs-admin]  (update server folder;
//        default = folder of APPCAST_URL in the config, like OLT)
//       [--type normal|critical|forced] [--below 1.2.0]
//       [--notes-editor notepad|terminal] [--yes] [--skip-build]
//
// --step build : signing key (created automatically the first time),
//                version, flutter build, <WORKSPACE>\dll\*.dll (VC++ runtime,
//                checked against the compiler) next to the exe,
//                zip -> dist\pending_release.json
// --step sign  : release notes, update type, sign + verify -> dist\appcast.xml
// --step all   : both (default)
//
// Every question has a default (Enter = default). Output goes to
// <WORKSPACE>\dist, <WORKSPACE>\release_notes\<version>\ and
// <WORKSPACE>\logs\release-<time>.log.
import 'dart:convert';
import 'dart:io';

import 'package:el_csadmin/features/updater/data/appcast/appcast_format.dart';
import 'package:el_csadmin/features/updater/domain/appcast_url_rules.dart';
import 'package:el_csadmin/features/updater/domain/entities/app_version.dart';

import 'src/appcast_tool.dart';
import 'src/release_plan.dart';
import 'src/tool_io.dart';

late final IOSink _log;
late final bool _yes;

Future<void> main(List<String> arguments) async {
  final ToolArgs args;
  try {
    args = ToolArgs.parse(arguments, flagNames: {'yes', 'skip-build'});
  } on ToolException catch (e) {
    stderr.writeln('ERROR: ${e.message}');
    exitCode = 64;
    return;
  }
  _yes = args.flag('yes');
  final repo = findRepoRoot();
  final home = Directory(
    (args['home'] ?? joinPath(repo.path, 'dist', 'release_home')).replaceAll(
      RegExp(r'[\\/]+$'),
      '',
    ),
  );
  final dist = joinPath(home.path, 'dist');
  final logs = joinPath(home.path, 'logs');
  Directory(dist).createSync(recursive: true);
  Directory(logs).createSync(recursive: true);
  Directory(joinPath(home.path, 'release_notes')).createSync(recursive: true);

  final stamp = DateTime.now()
      .toIso8601String()
      .substring(0, 19)
      .replaceAll(RegExp(r'[:T]'), '-');
  final step = (args['step'] ?? 'all').toLowerCase();
  final logFile = File(joinPath(logs, 'release-$step-$stamp.log'));
  _log = logFile.openWrite();
  try {
    await _release(args, step, repo, home, dist);
  } on ToolException catch (e) {
    _say('\nERROR: ${e.message}');
    exitCode = 1;
  } on FormatException catch (e) {
    _say('\nERROR: ${e.message}');
    exitCode = 1;
  } finally {
    _say('\nLog: ${logFile.path}');
    await _log.flush();
    await _log.close();
  }
}

Future<void> _release(
  ToolArgs args,
  String step,
  Directory repo,
  Directory home,
  String dist,
) async {
  if (!{'all', 'build', 'sign'}.contains(step)) {
    throw ToolException('--step must be all, build or sign');
  }
  final tool = AppcastTool(repo);
  _say(switch (step) {
    'build' => '=== CS Admin - Windows: COMPILE ===',
    'sign' => '=== CS Admin - Windows: SIGN + APPCAST ===',
    _ => '=== CS Admin - Windows release ===',
  });
  _say('Repo      : ${repo.path}');
  _say('Workspace : ${home.path}');

  // signing key -------------------------------------------------------------
  final key = args['key'] ?? tool.defaultPrivateKey;
  if (step == 'sign') {
    // The key must exist before compiling (its public half is inside the
    // app), so the sign step never creates one.
    if (!File(key).existsSync() || !File(tool.publicKeyAsset).existsSync()) {
      throw ToolException(
        'Signing key not found ($key).\n'
        'Run release_windows_build.bat (or release_windows.bat) first: it creates the key the first time and '
        'builds the app with the matching public key inside.',
      );
    }
  } else if (tool.ensureWindowsKeys(key: key, openssl: args['openssl'])) {
    _say('');
    _say('NEW signing key created (first release).');
    _say('  Private: $key');
    _say('    -> BACK IT UP NOW (flash disk / password manager).');
    _say('       Never commit or share it. Lost key = no more updates.');
    _say('  Public : ${tool.publicKeyAsset}');
    _say('    -> commit this file.');
    _say('');
  }
  _say('Signing key OK.');

  final localAppcast = joinPath(dist, 'appcast.xml');
  final pendingFile = File(joinPath(dist, 'pending_release.json'));

  late final AppVersion version;
  late final String baseUrl;
  late final String zipPath;
  String? configPath;

  if (step == 'sign') {
    // what the compile step left behind ---------------------------------------
    final pending = _readPending(pendingFile);
    version = pending.version;
    baseUrl = pending.baseUrl;
    zipPath = pending.zip;
    if (!File(zipPath).existsSync()) {
      throw ToolException(
        'Package not found: $zipPath. Run release_windows_build.bat.',
      );
    }
    _say('Package   : $zipPath');
    _say('Version   : ${version.full}');
    final local = await _syncAppcast(baseUrl, localAppcast);
    final last = local == null ? null : ReleasePlan.latestWindowsVersion(local);
    if (last != null && version < last) {
      throw ToolException(
        'The appcast already has ${last.full}, newer than ${version.full}. '
        'Run release_windows_build.bat again.',
      );
    }
  } else {
    // config ------------------------------------------------------------------
    final configArg =
        args['config'] ?? _ask('Config file', joinPath('config', 'prod.json'));
    final configFile = File(
      File(configArg).isAbsolute ? configArg : joinPath(repo.path, configArg),
    );
    if (!configFile.existsSync()) {
      throw ToolException('Config not found: ${configFile.path}');
    }
    configPath = configFile.path;
    final appcastUrl = _readAppcastUrl(configFile);
    if (AppcastUrlRules.parse(appcastUrl) == null) {
      _say(
        'WARNING: APPCAST_URL in ${configFile.path} is '
        '${appcastUrl.isEmpty ? 'empty' : 'not an http(s) address'}: the '
        'built app will not check for updates.',
      );
      if (!_confirm('Continue anyway?', false)) throw ToolException('Stopped.');
    } else {
      _say('APPCAST_URL: $appcastUrl');
    }

    // Checked before the long build; checked again against the compiler
    // after it.
    final runtimeDlls = _runtimeDlls(home);
    _say(
      'Runtime DLL: ${runtimeDlls.length} file(s) in '
      '${_runtimeDllDir(home)} (${_versionSummary(runtimeDlls)})',
    );

    baseUrl = _askServerFolder(
      args,
      ReleasePlan.defaultServerFolder(appcastUrl),
    );
    final local = await _syncAppcast(baseUrl, localAppcast);

    // version -----------------------------------------------------------------
    final pubspecText = File(
      joinPath(repo.path, 'pubspec.yaml'),
    ).readAsStringSync();
    final pubspecVersion =
        ReleasePlan.pubspecVersion(pubspecText) ?? AppVersion([0, 0, 0]);
    final last = local == null ? null : ReleasePlan.latestWindowsVersion(local);
    final suggested = ReleasePlan.suggestVersion(pubspecVersion, last);
    _say(
      'pubspec: ${pubspecVersion.full}   last release: ${last?.full ?? '-'}',
    );
    while (true) {
      final input = args['version'] ?? _ask('Version', suggested.full);
      final error = ReleasePlan.validateVersion(input, last);
      if (error == null) {
        version = AppVersion.parse(input);
        break;
      }
      _say('  $error');
      if (args['version'] != null || _yes) throw ToolException(error);
    }
    zipPath = joinPath(
      dist,
      ReleasePlan.versionFolder(version),
      ReleasePlan.zipName(version),
    );
  }

  // notes + type (asked before the long build in "all") ---------------------
  final meta = step == 'build'
      ? null
      : await _notesAndType(args, repo, home, version);

  // summary -----------------------------------------------------------------
  _say('\n--- Summary ---');
  _say('Version : ${version.full}');
  if (meta != null) {
    _say(
      'Type    : ${meta.kind.name}'
      '${meta.below == null ? '' : ' (below ${meta.below})'}',
    );
  }
  if (configPath != null) {
    _say('Config  : $configPath');
    _say('DLLs    : ${_runtimeDllDir(home)} (copied next to the exe)');
  }
  _say('Package : $zipPath');
  if (baseUrl.isNotEmpty) {
    _say('Server  : $baseUrl (latest appcast.xml read from here)');
  }
  _say(
    'URL     : ${ReleasePlan.versionFolder(version)}/'
    '${File(zipPath).uri.pathSegments.last} (relative to appcast.xml)',
  );
  final question = switch (step) {
    'build' => 'Compile now?',
    'sign' => 'Sign and add to appcast now?',
    _ => 'Build and sign now?',
  };
  if (!_confirm(question, true)) throw ToolException('Stopped.');

  // build + zip -------------------------------------------------------------
  if (step != 'sign') {
    final pubspecFile = File(joinPath(repo.path, 'pubspec.yaml'));
    final pubspecText = pubspecFile.readAsStringSync();
    final newPubspec = ReleasePlan.setPubspecVersion(pubspecText, version);
    if (newPubspec != pubspecText) {
      pubspecFile.writeAsStringSync(newPubspec);
      _say('pubspec.yaml version set to ${version.full}');
      // VS Code runs "flutter pub get" by itself when pubspec.yaml changes;
      // let it finish so the build's own pub get does not race with it
      // (both rebuild windows\flutter\ephemeral\.plugin_symlinks).
      await Future<void>.delayed(const Duration(seconds: 8));
    } else {
      _say('pubspec.yaml already has version ${version.full}');
    }

    final releaseDir = joinPath(
      repo.path,
      'build',
      'windows',
      'x64',
      'runner',
      'Release',
    );
    if (!args.flag('skip-build')) {
      // Build into an empty folder: files left there by running the exe
      // (csLog.csv, update.log, config) must never ship, and CMake skips
      // copying files that look newer than the build output.
      final old = Directory(releaseDir);
      if (old.existsSync()) old.deleteSync(recursive: true);
      final flutter = Platform.isWindows ? 'flutter.bat' : 'flutter';
      // Flutter compares the outputs of the previous build by their path
      // text and deletes the ones it does not see again. VS Code builds from
      // "e:\...", a command prompt from "E:\...": after such a switch Flutter
      // deletes windows\flutter\ephemeral right after copying it and the
      // build fails with "Cannot open source file ... cpp_client_wrapper".
      // Always build from the same spelling as VS Code.
      final buildDir = ReleasePlan.lowerDriveLetter(repo.absolute.path);
      Future<int> build() => runStreaming(
        flutter,
        ReleasePlan.flutterBuildArgs(version: version, configFile: configPath!),
        workingDirectory: buildDir,
        log: _log,
        runInShell: Platform.isWindows,
      );

      var code = await build();
      if (code != 0) {
        // A second run sees the first run's outputs and usually passes.
        _say(
          '\nBuild failed, trying once more.\n'
          'Close CS Admin and stop any debug session in VS Code first.',
        );
        code = await build();
      }
      if (code != 0) throw ToolException('flutter build failed ($code)');
    }

    if (!File(joinPath(releaseDir, '$appSlug.exe')).existsSync()) {
      throw ToolException('Build output not found: $releaseDir');
    }
    final leftovers = ReleasePlan.runtimeFiles
        .where((name) => File(joinPath(releaseDir, name)).existsSync())
        .toList();
    if (leftovers.isNotEmpty) {
      throw ToolException(
        'The build folder contains files made by running the app '
        '(${leftovers.join(', ')}). Run the release again without '
        '--skip-build.',
      );
    }
    _copyRuntimeDlls(home, repo, releaseDir);
    await _zip(releaseDir, zipPath);
    _say('Zip created: $zipPath');
    writeText(
      pendingFile.path,
      const JsonEncoder.withIndent(
        '  ',
      ).convert({'version': version.full, 'zip': zipPath, 'baseUrl': baseUrl}),
    );
  }

  // sign + appcast ----------------------------------------------------------
  if (meta != null) {
    tool.add(
      ToolArgs.parse(
        [
          ...ReleasePlan.appcastAddArgs(
            zip: zipPath,
            version: version,
            notesDir: meta.notesDir.path,
            kind: meta.kind,
            below: meta.below,
            distDir: dist,
            appcast: localAppcast,
          ).skip(1),
          '--key',
          key,
        ],
        flagNames: {'force', 'critical'},
      ),
    );
    _say('Signed and verified with the public key inside the app.');
    if (pendingFile.existsSync()) pendingFile.deleteSync();
  }

  _say('\n=== Done ===');
  _say('Next:');
  if (step == 'build') {
    _say(
      '  1. Run release_windows_sign.bat (signs the zip, writes dist\\appcast.xml)',
    );
  } else {
    _say(
      '  1. Upload: upload_release.bat, WinSCP or scp '
      '(version folder first, appcast.xml last, see PANDUAN_RILIS.txt)',
    );
    _say(
      '  2. Check APPCAST_URL (http(s)://<server>/<folder>/appcast.xml) in a browser',
    );
    _say('  3. Run make_install_package.bat (setup.exe for new users)');
    _say('  4. Commit pubspec.yaml (version ${version.full})');
  }
}

/// Reads dist\pending_release.json written by the compile step.
({AppVersion version, String zip, String baseUrl}) _readPending(File file) {
  if (!file.existsSync()) {
    throw ToolException(
      'Nothing to sign: ${file.path} not found.\n'
      'Run release_windows_build.bat first (or this release was already signed).',
    );
  }
  final data = jsonDecode(file.readAsStringSync());
  if (data is! Map) throw ToolException('Broken file: ${file.path}');
  final version = AppVersion.tryParse('${data['version']}');
  final zip = '${data['zip'] ?? ''}';
  final baseUrl = '${data['baseUrl'] ?? ''}';
  if (version == null || zip.isEmpty) {
    throw ToolException(
      'Broken file: ${file.path}. Run release_windows_build.bat again.',
    );
  }
  return (version: version, zip: zip, baseUrl: baseUrl);
}

/// Downloads the server appcast and replaces the local copy when the server
/// is newer. Returns the local appcast (null when there is none yet).
Future<AppcastDocument?> _syncAppcast(String baseUrl, String localPath) async {
  AppcastDocument? local = File(localPath).existsSync()
      ? AppcastDocument.parse(File(localPath).readAsStringSync())
      : null;
  if (baseUrl.isEmpty) {
    _say(
      local == null
          ? 'Appcast: no dist\\appcast.xml yet, first release.'
          : 'Appcast: dist\\appcast.xml (local copy).',
    );
    return local;
  }
  final serverXml = await _get('$baseUrl/appcast.xml');
  if (serverXml.status == 404) {
    _say('Server has no appcast yet (404): first release.');
  } else if (serverXml.body != null) {
    final server = AppcastDocument.parse(serverXml.body!);
    if (ReleasePlan.serverIsNewer(server, local)) {
      writeText(localPath, serverXml.body!);
      local = server;
      _say('Server appcast is newer: local copy replaced.');
    } else {
      _say('Local appcast is up to date with the server.');
    }
  } else {
    _say(
      'WARNING: server not reachable (${serverXml.error}); using the local '
      'appcast.',
    );
  }
  return local;
}

Future<({Directory notesDir, ReleaseKind kind, String? below})> _notesAndType(
  ToolArgs args,
  Directory repo,
  Directory home,
  AppVersion version,
) async {
  final notesDir = Directory(
    joinPath(home.path, 'release_notes', ReleasePlan.versionFolder(version)),
  )..createSync(recursive: true);
  final languages = _languages(repo);
  _say('Release notes (${languages.join(', ')}) in ${notesDir.path}');
  for (final lang in languages) {
    final file = File(joinPath(notesDir.path, '$lang.md'));
    if (file.existsSync() &&
        !ReleasePlan.isTemplate(file.readAsStringSync(), lang, version)) {
      _say('  $lang.md exists: reused.');
      continue;
    }
    writeText(file.path, ReleasePlan.notesTemplate(lang, version));
    if (_yes) continue;
    final editor =
        args['notes-editor'] ??
        _ask('  $lang: 1 = Notepad, 2 = type here', '1');
    if (editor == '2' || editor == 'terminal') {
      _say(
        '  Type the notes for "$lang" (one "- item" per line). Empty line '
        'ends.',
      );
      final lines = <String>[
        ReleasePlan.notesTemplate(lang, version).split('\n').first,
        '',
      ];
      while (true) {
        final line = stdin.readLineSync(encoding: utf8) ?? '';
        if (line.trim().isEmpty) break;
        lines.add(
          line.trim().startsWith('-') ? line.trim() : '- ${line.trim()}',
        );
      }
      writeText(file.path, '${lines.join('\n')}\n');
    } else {
      // Windows 11 Notepad may return at once (opens as a tab): never wait
      // for the process, ask the user to press Enter instead.
      await Process.start('notepad.exe', [
        file.path,
      ], mode: ProcessStartMode.detached);
      _ask('  Edit $lang.md in Notepad, SAVE it, then press Enter', '');
    }
  }

  final typeInput =
      args['type'] ??
      _ask('Type: 1 = Normal, 2 = Important, 3 = Required', '1');
  final kind = switch (typeInput.trim().toLowerCase()) {
    '2' || 'critical' || 'important' => ReleaseKind.critical,
    '3' || 'forced' || 'required' => ReleaseKind.forced,
    _ => ReleaseKind.normal,
  };
  String? below = args['below'];
  if (kind != ReleaseKind.normal && below == null && !_yes) {
    final input = _ask(
      '  Only for versions below (empty = every older version)',
      '',
    );
    below = input.trim().isEmpty ? null : input.trim();
  }
  if (below != null && AppVersion.tryParse(below) == null) {
    throw ToolException('Invalid version: $below');
  }
  return (notesDir: notesDir, kind: kind, below: below);
}

String _readAppcastUrl(File config) {
  final data = jsonDecode(config.readAsStringSync());
  if (data is! Map) throw ToolException('Config is not a JSON object');
  // Only APPCAST_URL is read; nothing else from the config is printed.
  final value = data['APPCAST_URL'];
  return value is String ? value.trim() : '';
}

/// The update server folder, like "URL folder dist di server" in the OLT
/// release script: the default is the folder of APPCAST_URL, so Enter is
/// enough. The newest appcast.xml is read from there before building.
/// Empty (no APPCAST_URL, or typed "-") = use dist\appcast.xml only.
String _askServerFolder(ToolArgs args, String fallback) {
  while (true) {
    final input =
        args['base-url'] ??
        _ask(
          'Update server folder (where dist is uploaded, "-" = local copy only)',
          fallback,
        );
    final text = input.trim();
    if (text.isEmpty || text == '-') return '';
    final folder = ReleasePlan.serverFolder(text);
    if (folder != null) return folder;
    _say('  Not an http(s) address: $input');
    if (args['base-url'] != null || _yes) {
      throw ToolException('No update server folder.');
    }
  }
}

List<String> _languages(Directory repo) {
  final dir = Directory(joinPath(repo.path, 'lib', 'core', 'i18n'));
  final langs = <String>{};
  if (dir.existsSync()) {
    for (final f in dir.listSync().whereType<File>()) {
      final name = f.uri.pathSegments.last;
      final m = RegExp(
        r'^strings(?:_([a-zA-Z-]+))?\.i18n\.json$',
      ).firstMatch(name);
      if (m != null) langs.add((m.group(1) ?? 'en').toLowerCase());
    }
  }
  final list = langs.toList()..sort();
  list.remove('en');
  return ['en', ...list];
}

Future<({int status, String? body, String? error})> _get(String url) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    final request = await client.getUrl(Uri.parse(url));
    request.headers.set('Cache-Control', 'no-cache');
    final response = await request.close().timeout(const Duration(seconds: 15));
    final body = await response.transform(utf8.decoder).join();
    if (response.statusCode == 200) {
      return (status: 200, body: body, error: null);
    }
    return (
      status: response.statusCode,
      body: null,
      error: 'HTTP ${response.statusCode}',
    );
  } catch (e) {
    return (status: 0, body: null, error: '$e');
  } finally {
    client.close(force: true);
  }
}

String _runtimeDllDir(Directory home) =>
    joinPath(home.path, ReleasePlan.runtimeDllFolder);

const _runtimeDllHelp =
    'Copy the files from the Visual Studio folder\n'
    r'  C:\Program Files\Microsoft Visual Studio\2022\<edition>\VC\Redist\MSVC\<newest>\x64\Microsoft.VC143.CRT'
    '\n'
    'into the dll folder of the release workspace (see PANDUAN_RILIS.txt).';

/// The DLLs of `<WORKSPACE>\dll` with their file versions; throws when the
/// folder is missing or incomplete.
Map<String, String?> _runtimeDlls(Directory home) {
  final dir = Directory(_runtimeDllDir(home));
  if (!dir.existsSync()) {
    throw ToolException(
      'Runtime DLL folder not found: ${dir.path}\n$_runtimeDllHelp',
    );
  }
  final versions = _fileVersions(dir.path);
  final problem = ReleasePlan.runtimeDllFilesProblem(versions);
  if (problem != null) throw ToolException('$problem\n$_runtimeDllHelp');
  return versions;
}

/// Copies the DLLs of `<WORKSPACE>\dll` next to the built exe after
/// checking them against the MSVC compiler of the build.
void _copyRuntimeDlls(Directory home, Directory repo, String releaseDir) {
  final versions = _runtimeDlls(home);
  final dllDir = _runtimeDllDir(home);
  // Files of the build; a DLL copied by an earlier run (--skip-build keeps
  // the folder) is not a clash.
  final buildFiles = Directory(releaseDir)
      .listSync()
      .whereType<File>()
      .map((f) => f.uri.pathSegments.last)
      .where((name) {
        final source = versions.keys.firstWhere(
          (n) => n.toLowerCase() == name.toLowerCase(),
          orElse: () => '',
        );
        return source.isEmpty ||
            !_sameBytes(
              File(joinPath(dllDir, source)),
              File(joinPath(releaseDir, name)),
            );
      });
  final compiler = _compilerVersion(repo);
  final problem = ReleasePlan.runtimeDllBuildProblem(
    versions,
    compiler: compiler,
    buildFiles: buildFiles,
  );
  if (problem != null) throw ToolException('$problem\n$_runtimeDllHelp');
  for (final name in versions.keys) {
    File(joinPath(dllDir, name)).copySync(joinPath(releaseDir, name));
  }
  _say(
    'Runtime DLLs copied: ${versions.length} file(s), '
    '${_versionSummary(versions)} (compiler $compiler)',
  );
}

bool _sameBytes(File a, File b) {
  if (!b.existsSync() || a.lengthSync() != b.lengthSync()) return false;
  final x = a.readAsBytesSync();
  final y = b.readAsBytesSync();
  for (var i = 0; i < x.length; i++) {
    if (x[i] != y[i]) return false;
  }
  return true;
}

/// MSVC version CMake recorded for the Windows build, from the newest
/// `build\windows\x64\CMakeFiles\<cmake>\CMakeCXXCompiler.cmake`.
String? _compilerVersion(Directory repo) {
  final dir = Directory(
    joinPath(repo.path, 'build', 'windows', 'x64', 'CMakeFiles'),
  );
  if (!dir.existsSync()) return null;
  final files =
      dir
          .listSync()
          .whereType<Directory>()
          .map((d) => File(joinPath(d.path, 'CMakeCXXCompiler.cmake')))
          .where((f) => f.existsSync())
          .toList()
        ..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
  for (final file in files) {
    final version = ReleasePlan.compilerVersion(file.readAsStringSync());
    if (version != null) return version;
  }
  return null;
}

/// File versions of the DLLs in [dir] (null when a file has none), read
/// with .NET; the folder goes through an environment variable.
Map<String, String?> _fileVersions(String dir) {
  const script =
      r"$ErrorActionPreference = 'Stop'; "
      r'Get-ChildItem -LiteralPath $env:DLL_DIR -Filter *.dll -File | '
      r'ForEach-Object { $v = $_.VersionInfo; '
      r"if ($v.FileVersion) { '{0}|{1}.{2}.{3}.{4}' -f $_.Name, "
      r'$v.FileMajorPart, $v.FileMinorPart, $v.FileBuildPart, '
      r"$v.FilePrivatePart } else { '{0}|' -f $_.Name } }";
  final result = Process.runSync(
    'powershell.exe',
    ['-NoProfile', '-NonInteractive', '-Command', script],
    environment: {'DLL_DIR': dir},
  );
  if (result.exitCode != 0) {
    throw ToolException(
      'Cannot read the DLL versions in $dir: ${'${result.stderr}'.trim()}',
    );
  }
  final versions = <String, String?>{};
  for (final line in const LineSplitter().convert('${result.stdout}')) {
    final i = line.indexOf('|');
    if (i <= 0) continue;
    final version = line.substring(i + 1).trim();
    versions[line.substring(0, i).trim()] = version.isEmpty ? null : version;
  }
  return versions;
}

String _versionSummary(Map<String, String?> versions) {
  final distinct = versions.values.map((v) => v ?? 'no version').toSet();
  return distinct.length == 1
      ? 'version ${distinct.first}'
      : 'versions ${distinct.join(', ')}';
}

/// Zips the Release folder with .NET ZipFile; paths go through environment
/// variables so spaces and quotes are safe.
Future<void> _zip(String sourceDir, String zipPath) async {
  final zip = File(zipPath);
  zip.parent.createSync(recursive: true);
  if (zip.existsSync()) zip.deleteSync();
  const script =
      r"$ErrorActionPreference = 'Stop'; "
      r'Add-Type -AssemblyName System.IO.Compression.FileSystem; '
      r'[System.IO.Compression.ZipFile]::CreateFromDirectory('
      r'$env:RELEASE_SOURCE, $env:RELEASE_ZIP, '
      r'[System.IO.Compression.CompressionLevel]::Optimal, $false)';
  final code = await runStreaming(
    'powershell.exe',
    [
      '-NoProfile',
      '-NonInteractive',
      '-ExecutionPolicy',
      'Bypass',
      '-Command',
      script,
    ],
    environment: {'RELEASE_SOURCE': sourceDir, 'RELEASE_ZIP': zipPath},
    log: _log,
  );
  if (code != 0 || !zip.existsSync()) throw ToolException('Zip failed ($code)');
}

void _say(String message) {
  stdout.writeln(message);
  _log.writeln(message);
}

String _ask(String question, String defaultValue) {
  if (_yes) {
    _log.writeln('$question [$defaultValue] -> $defaultValue');
    return defaultValue;
  }
  stdout.write(
    defaultValue.isEmpty ? '$question: ' : '$question [$defaultValue]: ',
  );
  final input = stdin.readLineSync(encoding: utf8)?.trim() ?? '';
  final value = input.isEmpty ? defaultValue : input;
  _log.writeln('$question [$defaultValue] -> $value');
  return value;
}

bool _confirm(String question, bool defaultValue) {
  final answer = _ask('$question (y/n)', defaultValue ? 'y' : 'n');
  return answer.toLowerCase().startsWith('y');
}
