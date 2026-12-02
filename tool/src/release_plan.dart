// Pure decisions used by tool/release.dart (unit tested in test/).
import 'package:el_csadmin/features/updater/data/appcast/appcast_format.dart';
import 'package:el_csadmin/features/updater/domain/appcast_url_rules.dart';
import 'package:el_csadmin/features/updater/domain/entities/app_version.dart';

const appFolder = 'CSAdmin';
const appSlug = 'cs_admin';

enum ReleaseKind { normal, critical, forced }

class ReleasePlan {
  const ReleasePlan._();

  /// Files the app writes next to its exe. They must never be in a release
  /// package (csLog.csv holds session tokens).
  static const runtimeFiles = [
    'csLog.csv',
    'update.log',
    'testing.txt',
    'config',
  ];

  /// Name of the folder in the workspace whose DLLs ship next to the exe.
  static const runtimeDllFolder = 'dll';

  /// The Visual C++ runtime DLLs the exe and the plugins import. They ship
  /// next to the exe so CS Admin runs on PCs without the VC++
  /// Redistributable (like old CS Admin).
  static const requiredRuntimeDlls = [
    'msvcp140.dll',
    'vcruntime140.dll',
    'vcruntime140_1.dll',
  ];

  /// Visual C++ runtime DLLs: their version must not be older than the
  /// compiler that built the app. Other DLLs are copied without a check.
  static bool isVcRuntimeDll(String name) => RegExp(
    r'^(msvcp|vcruntime|concrt|vccorlib)140(_\w+)?\.dll$',
    caseSensitive: false,
  ).hasMatch(name);

  /// `19.44.35228.0` from CMake's CMakeCXXCompiler.cmake, or null.
  static String? compilerVersion(String cmakeCompilerFile) => RegExp(
    r'set\(CMAKE_CXX_COMPILER_VERSION\s+"([\d.]+)"\)',
  ).firstMatch(cmakeCompilerFile)?.group(1);

  /// Oldest runtime for an MSVC compiler: compiler 19.44 needs runtime
  /// 14.44 or newer. Null when [compiler] is not an MSVC 19.x version.
  static List<int>? minRuntimeFor(String compiler) {
    final m = RegExp(r'^19\.(\d+)').firstMatch(compiler.trim());
    return m == null ? null : [14, int.parse(m.group(1)!)];
  }

  /// Problems with the files in the dll folder (checked before building).
  /// [versions] maps each DLL name to its file version (null = no version).
  static String? runtimeDllFilesProblem(Map<String, String?> versions) {
    if (versions.isEmpty) {
      return 'The $runtimeDllFolder folder has no DLL.';
    }
    final names = versions.keys.map((n) => n.toLowerCase()).toSet();
    final missing = requiredRuntimeDlls.where((n) => !names.contains(n));
    if (missing.isNotEmpty) {
      return 'Missing in the $runtimeDllFolder folder: ${missing.join(', ')}.';
    }
    final unknown = versions.entries
        .where((e) => isVcRuntimeDll(e.key) && _versionParts(e.value) == null)
        .map((e) => e.key);
    if (unknown.isNotEmpty) {
      return 'No file version in: ${unknown.join(', ')}.';
    }
    return null;
  }

  /// Problems after building: runtime DLLs older than the compiler, or
  /// DLLs that would overwrite files of the build ([buildFiles]).
  static String? runtimeDllBuildProblem(
    Map<String, String?> versions, {
    required String? compiler,
    required Iterable<String> buildFiles,
  }) {
    final built = buildFiles.map((n) => n.toLowerCase()).toSet();
    // The Flutter build never makes VC++ runtime DLLs: one in the build
    // folder is a copy from an earlier run (--skip-build keeps the folder).
    final clashes = versions.keys.where(
      (n) => !isVcRuntimeDll(n) && built.contains(n.toLowerCase()),
    );
    if (clashes.isNotEmpty) {
      return 'These DLLs would overwrite files of the build: '
          '${clashes.join(', ')}. Remove them from the $runtimeDllFolder '
          'folder.';
    }
    final min = compiler == null ? null : minRuntimeFor(compiler);
    if (min == null) {
      return 'Cannot read the MSVC compiler version of the build '
          '(${compiler ?? 'not found'}), so the runtime DLLs cannot be '
          'checked.';
    }
    final old = versions.entries
        .where((e) {
          if (!isVcRuntimeDll(e.key)) return false;
          final parts = _versionParts(e.value);
          return parts == null || _compare(parts, min) < 0;
        })
        .map((e) => '${e.key} ${e.value}');
    if (old.isNotEmpty) {
      return 'Runtime DLLs older than the compiler ($compiler needs '
          '${min.join('.')} or newer): ${old.join(', ')}.';
    }
    return null;
  }

  static List<int>? _versionParts(String? version) {
    final text = version?.trim() ?? '';
    if (!RegExp(r'^\d+(\.\d+)+$').hasMatch(text)) return null;
    return text.split('.').map(int.parse).toList();
  }

  static int _compare(List<int> a, List<int> b) {
    for (var i = 0; i < a.length || i < b.length; i++) {
      final x = i < a.length ? a[i] : 0;
      final y = i < b.length ? b[i] : 0;
      if (x != y) return x.compareTo(y);
    }
    return 0;
  }

  /// Pubspec version when it is newer than the last release, otherwise the
  /// last release with patch + 1 and build + 1.
  static AppVersion suggestVersion(AppVersion pubspec, AppVersion? last) {
    if (last == null) return pubspec.build > 0 ? pubspec : _withBuild(pubspec);
    if (pubspec > last) {
      return pubspec.build > 0
          ? pubspec
          : AppVersion(pubspec.parts, build: last.build + 1);
    }
    return last.nextPatch();
  }

  static AppVersion _withBuild(AppVersion v) => AppVersion(v.parts, build: 1);

  /// Only `x.y.z+n` (n >= 1) newer than [last].
  static String? validateVersion(String input, AppVersion? last) {
    final text = input.trim();
    if (!RegExp(r'^\d+\.\d+\.\d+\+\d+$').hasMatch(text)) {
      return 'Use the form x.y.z+n, for example 1.2.3+4';
    }
    final version = AppVersion.parse(text);
    if (version.build < 1) return 'The build number (+n) must be 1 or more';
    if (last != null && version <= last) {
      return 'Version must be newer than ${last.full}';
    }
    return null;
  }

  /// The update folder on the server (where appcast.xml and the version
  /// folders go), without a trailing slash. Accepts the folder or the full
  /// APPCAST_URL; a bare `host:port/folder` gets `http://`. Null when it is
  /// not an http(s) address.
  static String? serverFolder(String input) {
    var text = input.trim().replaceAll(RegExp(r'/+$'), '');
    if (text.isEmpty) return null;
    if (!RegExp(
      r'^[a-z][a-z0-9+.-]*://',
      caseSensitive: false,
    ).hasMatch(text)) {
      text = 'http://$text';
    }
    if (text.toLowerCase().endsWith('/appcast.xml')) {
      return AppcastUrlRules.folderOf(text);
    }
    // A folder is the appcast's folder once a file name is added to it.
    final folder = AppcastUrlRules.folderOf('$text/appcast.xml');
    return folder;
  }

  /// The server folder the release asks for by default: the folder of
  /// APPCAST_URL in the config, like the OLT release script. Empty when the
  /// config has no usable APPCAST_URL.
  static String defaultServerFolder(String? appcastUrl) =>
      AppcastUrlRules.folderOf(appcastUrl) ?? '';

  /// Folder name on the server and in dist/: `1.2.3_4` (no '+' in URLs).
  static String versionFolder(AppVersion v) => '${v.shortLabel}_${v.build}';

  static String zipName(AppVersion v) => '$appFolder-${v.shortLabel}-win64.zip';

  /// Newest Windows version in an appcast document.
  static AppVersion? latestWindowsVersion(AppcastDocument doc) {
    AppVersion? best;
    for (final item in doc.items) {
      final v = item.enclosureFor('windows')?.parsedVersion;
      if (v != null && (best == null || v > best)) best = v;
    }
    return best;
  }

  /// True when the server appcast has a newer Windows release than the
  /// local copy (then the local copy must be replaced).
  static bool serverIsNewer(AppcastDocument server, AppcastDocument? local) {
    final s = latestWindowsVersion(server);
    if (s == null) return false;
    final l = local == null ? null : latestWindowsVersion(local);
    return l == null || s > l;
  }

  static String notesTemplate(String language, AppVersion version) {
    final v = version.shortLabel;
    return switch (language) {
      'id' => '## Yang baru di $v\n\n- \n',
      _ => "## What's new in $v\n\n- \n",
    };
  }

  /// True when the notes still equal the untouched template.
  static bool isTemplate(String notes, String language, AppVersion version) =>
      notes.trim() == notesTemplate(language, version).trim() ||
      notes.trim().isEmpty;

  /// `E:\x` -> `e:\x`: the drive letter as VS Code writes it, so release
  /// builds and debug builds record the same paths.
  static String lowerDriveLetter(String path) =>
      RegExp(r'^[A-Za-z]:').hasMatch(path)
      ? '${path[0].toLowerCase()}${path.substring(1)}'
      : path;

  static List<String> flutterBuildArgs({
    required AppVersion version,
    required String configFile,
  }) => [
    'build',
    'windows',
    '--release',
    '--build-name=${version.shortLabel}',
    '--build-number=${version.build}',
    '--dart-define-from-file=$configFile',
  ];

  /// No `--base-url`: the package URL in appcast.xml stays relative.
  static List<String> appcastAddArgs({
    required String zip,
    required AppVersion version,
    required String notesDir,
    required ReleaseKind kind,
    String? below,
    required String distDir,
    required String appcast,
  }) => [
    'add',
    '--platform',
    'windows',
    '--file',
    zip,
    '--version',
    version.full,
    '--notes',
    notesDir,
    if (kind == ReleaseKind.critical && below == null) '--critical',
    if (kind == ReleaseKind.critical && below != null) ...[
      '--critical-below',
      below,
    ],
    if (kind == ReleaseKind.forced && below == null) '--force',
    if (kind == ReleaseKind.forced && below != null) ...[
      '--force-below',
      below,
    ],
    '--dist',
    distDir,
    '--appcast',
    appcast,
  ];

  /// Rewrites the `version:` line of pubspec.yaml.
  static String setPubspecVersion(String pubspec, AppVersion version) {
    final pattern = RegExp(r'^version:\s*.*$', multiLine: true);
    if (!pattern.hasMatch(pubspec)) {
      throw const FormatException('pubspec.yaml has no version line');
    }
    return pubspec.replaceFirst(pattern, 'version: ${version.full}');
  }

  static AppVersion? pubspecVersion(String pubspec) {
    final m = RegExp(r'^version:\s*(\S+)', multiLine: true).firstMatch(pubspec);
    return m == null ? null : AppVersion.tryParse(m.group(1));
  }
}
