import 'package:flutter_test/flutter_test.dart';
import 'package:el_csadmin/features/updater/data/appcast/appcast_format.dart';
import 'package:el_csadmin/features/updater/domain/entities/app_version.dart';

import '../../tool/src/appcast_tool.dart';
import '../../tool/src/markdown_html.dart';
import '../../tool/src/release_plan.dart';
import '../../tool/src/tool_io.dart';

AppVersion v(String s) => AppVersion.parse(s);

AppcastItem item(String version, {String os = 'windows'}) => AppcastItem(
  title: 'Version $version',
  enclosures: [
    AppcastEnclosure(url: 'http://x/$version.zip', version: version, os: os),
  ],
);

void main() {
  group('release plan', () {
    test('suggests pubspec when newer, otherwise patch+1 and build+1', () {
      expect(
        ReleasePlan.suggestVersion(v('1.3.0+9'), v('1.2.0+5')).full,
        '1.3.0+9',
      );
      expect(
        ReleasePlan.suggestVersion(v('1.3.0'), v('1.2.0+5')).full,
        '1.3.0+6',
      );
      expect(
        ReleasePlan.suggestVersion(v('1.2.0+5'), v('1.2.0+5')).full,
        '1.2.1+6',
      );
      expect(ReleasePlan.suggestVersion(v('0.1.4'), null).full, '0.1.4+1');
    });

    test('validates x.y.z+n and newer than the last release', () {
      expect(ReleasePlan.validateVersion('1.2.3+4', v('1.2.3+3')), isNull);
      expect(ReleasePlan.validateVersion('1.2.3', null), isNotNull);
      expect(ReleasePlan.validateVersion('1.2.3+0', null), isNotNull);
      expect(ReleasePlan.validateVersion('1.2.3+3', v('1.2.3+3')), isNotNull);
    });

    test('update server folder: folder, full APPCAST_URL, or invalid', () {
      expect(
        ReleasePlan.serverFolder('http://192.168.0.234:5500/cs-admin/'),
        'http://192.168.0.234:5500/cs-admin',
      );
      expect(
        ReleasePlan.serverFolder(
          'http://192.168.0.235:8090/cs-admin/appcast.xml',
        ),
        'http://192.168.0.235:8090/cs-admin',
        reason: 'the APPCAST_URL itself is accepted',
      );
      expect(
        ReleasePlan.serverFolder('192.168.0.235:8090/cs-admin'),
        'http://192.168.0.235:8090/cs-admin',
      );
      expect(
        ReleasePlan.serverFolder('https://cs.example.com'),
        'https://cs.example.com',
      );
      expect(ReleasePlan.serverFolder(''), isNull);
      expect(ReleasePlan.serverFolder('ftp://h/a'), isNull);
    });

    test('default server folder comes from APPCAST_URL, like OLT', () {
      expect(
        ReleasePlan.defaultServerFolder(
          'http://192.168.0.234:5500/cs-admin/appcast.xml',
        ),
        'http://192.168.0.234:5500/cs-admin',
      );
      expect(ReleasePlan.defaultServerFolder(''), '');
      expect(ReleasePlan.defaultServerFolder(null), '');
    });

    test('names, templates and pubspec rewrite', () {
      expect(ReleasePlan.zipName(v('1.2.3+4')), 'CSAdmin-1.2.3-win64.zip');
      expect(ReleasePlan.versionFolder(v('1.2.3+4')), '1.2.3_4');
      expect(
        ReleasePlan.notesTemplate('id', v('1.2.3+4')),
        startsWith('## Yang baru di 1.2.3'),
      );
      expect(
        ReleasePlan.notesTemplate('en', v('1.2.3+4')),
        startsWith("## What's new in 1.2.3"),
      );
      expect(
        ReleasePlan.isTemplate(
          ReleasePlan.notesTemplate('en', v('1.2.3+4')),
          'en',
          v('1.2.3+4'),
        ),
        isTrue,
      );
      const pubspec = 'name: cs_admin\nversion: 0.1.4\n\nenvironment:\n';
      final updated = ReleasePlan.setPubspecVersion(pubspec, v('0.1.5+2'));
      expect(updated, contains('version: 0.1.5+2\n'));
      expect(ReleasePlan.pubspecVersion(updated)!.full, '0.1.5+2');
    });

    test('flutter build and appcast add arguments', () {
      expect(
        ReleasePlan.flutterBuildArgs(
          version: v('1.2.3+4'),
          configFile: 'c.json',
        ),
        [
          'build',
          'windows',
          '--release',
          '--build-name=1.2.3',
          '--build-number=4',
          '--dart-define-from-file=c.json',
        ],
      );
      final args = ReleasePlan.appcastAddArgs(
        zip: 'a.zip',
        version: v('1.2.3+4'),
        notesDir: 'n',
        kind: ReleaseKind.forced,
        below: '1.2.0',
        distDir: 'd',
        appcast: 'd/appcast.xml',
      );
      expect(args, containsAllInOrder(['--force-below', '1.2.0']));
      expect(args, isNot(contains('--force')));
      expect(
        args,
        isNot(contains('--base-url')),
        reason: 'package URLs stay relative to appcast.xml',
      );
      final critical = ReleasePlan.appcastAddArgs(
        zip: 'a.zip',
        version: v('1.2.3+4'),
        notesDir: 'n',
        kind: ReleaseKind.critical,
        distDir: 'd',
        appcast: 'd/appcast.xml',
      );
      expect(critical, contains('--critical'));
    });

    test('server appcast newer than the local copy', () {
      final server = AppcastDocument(items: [item('1.3.0+7')]);
      final local = AppcastDocument(items: [item('1.2.0+5')]);
      expect(ReleasePlan.serverIsNewer(server, local), isTrue);
      expect(ReleasePlan.serverIsNewer(local, server), isFalse);
      expect(ReleasePlan.serverIsNewer(server, null), isTrue);
    });
  });

  test('merge replaces same version, sorts newest first, keeps N per OS', () {
    var doc = const AppcastDocument(title: 'Monitoring App');
    for (final version in ['1.0.0+1', '1.1.0+2', '1.2.0+3']) {
      doc = AppcastTool.mergeItem(
        doc,
        item(version),
        platform: 'windows',
        keep: 2,
      );
    }
    doc = AppcastTool.mergeItem(doc, item('7', os: 'macos'), platform: 'macos');
    doc = AppcastTool.mergeItem(
      doc,
      AppcastItem(title: 'again', enclosures: item('1.2.0+3').enclosures),
      platform: 'windows',
      keep: 2,
    );
    final windows = doc.items
        .where((i) => i.enclosures.first.os == 'windows')
        .map((i) => '${i.title}:${i.enclosures.first.version}')
        .toList();
    expect(windows, ['again:1.2.0+3', 'Version 1.1.0+2:1.1.0+2']);
    expect(
      doc.items.where((i) => i.enclosures.first.os == 'macos'),
      hasLength(1),
    );
  });

  test('markdown to HTML', () {
    final html = markdownToHtml(
      "## What's new\n\n- **Fast** start\n- `code` <b>\n\nThanks & bye",
    );
    expect(html, contains("<h2>What's new</h2>"));
    expect(html, contains('<li><strong>Fast</strong> start</li>'));
    expect(html, contains('<li><code>code</code> &lt;b&gt;</li>'));
    expect(html, contains('<p>Thanks &amp; bye</p>'));
  });

  test('build path uses a lowercase drive letter like VS Code', () {
    expect(ReleasePlan.lowerDriveLetter(r'E:\MyProject\a'), r'e:\MyProject\a');
    expect(ReleasePlan.lowerDriveLetter(r'e:\MyProject\a'), r'e:\MyProject\a');
    expect(ReleasePlan.lowerDriveLetter('/home/a'), '/home/a');
  });

  group('runtime DLLs', () {
    const current = {
      'msvcp140.dll': '14.44.35211.0',
      'msvcp140_1.dll': '14.44.35211.0',
      'vcruntime140.dll': '14.44.35211.0',
      'vcruntime140_1.dll': '14.44.35211.0',
    };

    test('compiler version from CMakeCXXCompiler.cmake', () {
      const cmake =
          'set(CMAKE_CXX_COMPILER_ID "MSVC")\n'
          'set(CMAKE_CXX_COMPILER_VERSION "19.44.35228.0")\n'
          'set(CMAKE_CXX_COMPILER_VERSION_INTERNAL "")\n';
      expect(ReleasePlan.compilerVersion(cmake), '19.44.35228.0');
      expect(ReleasePlan.compilerVersion('nothing'), isNull);
      expect(ReleasePlan.minRuntimeFor('19.44.35228.0'), [14, 44]);
      expect(ReleasePlan.minRuntimeFor('19.50.1'), [14, 50]);
      expect(ReleasePlan.minRuntimeFor('15.0.1'), isNull);
    });

    test('only VC++ runtime DLLs get a version check', () {
      expect(ReleasePlan.isVcRuntimeDll('msvcp140.dll'), isTrue);
      expect(ReleasePlan.isVcRuntimeDll('MSVCP140_2.DLL'), isTrue);
      expect(ReleasePlan.isVcRuntimeDll('vcruntime140_1.dll'), isTrue);
      expect(ReleasePlan.isVcRuntimeDll('concrt140.dll'), isTrue);
      expect(ReleasePlan.isVcRuntimeDll('sqlite3.dll'), isFalse);
      expect(ReleasePlan.isVcRuntimeDll('flutter_windows.dll'), isFalse);
    });

    test('dll folder must hold the required files', () {
      expect(ReleasePlan.runtimeDllFilesProblem(current), isNull);
      expect(
        ReleasePlan.runtimeDllFilesProblem({
          'MSVCP140.DLL': '14.44.1.0',
          'VCRUNTIME140.dll': '14.44.1.0',
          'vcruntime140_1.dll': '14.44.1.0',
        }),
        isNull,
        reason: 'names are not case sensitive',
      );
      expect(ReleasePlan.runtimeDllFilesProblem({}), contains('no DLL'));
      expect(
        ReleasePlan.runtimeDllFilesProblem(
          {...current}..remove('vcruntime140_1.dll'),
        ),
        contains('vcruntime140_1.dll'),
      );
      expect(
        ReleasePlan.runtimeDllFilesProblem({...current, 'msvcp140.dll': null}),
        contains('No file version'),
      );
      expect(
        ReleasePlan.runtimeDllFilesProblem({...current, 'other.dll': null}),
        isNull,
        reason: 'non-runtime DLLs need no version',
      );
    });

    test('runtime must not be older than the compiler', () {
      String? check(Map<String, String?> v, String? compiler) =>
          ReleasePlan.runtimeDllBuildProblem(
            v,
            compiler: compiler,
            buildFiles: const ['cs_admin.exe', 'flutter_windows.dll'],
          );
      expect(check(current, '19.44.35228.0'), isNull);
      expect(check(current, '19.38.33135.0'), isNull, reason: 'newer is fine');
      final old = check({
        ...current,
        'msvcp140.dll': '14.38.33135.0',
      }, '19.44.35228.0');
      expect(old, contains('msvcp140.dll 14.38.33135.0'));
      expect(old, contains('14.44 or newer'));
      expect(check(current, '19.50.1.0'), contains('14.50'));
      expect(check(current, null), contains('compiler version'));
      expect(
        check({...current, 'other.dll': '1.0.0.0'}, '19.44.35228.0'),
        isNull,
      );
    });

    test('DLLs must not overwrite files of the build', () {
      final problem = ReleasePlan.runtimeDllBuildProblem(
        {...current, 'Flutter_Windows.dll': '1.0.0.0'},
        compiler: '19.44.35228.0',
        buildFiles: const ['cs_admin.exe', 'flutter_windows.dll'],
      );
      expect(problem, contains('Flutter_Windows.dll'));
      expect(
        ReleasePlan.runtimeDllBuildProblem(
          current,
          compiler: '19.44.35228.0',
          buildFiles: const ['cs_admin.exe', 'msvcp140.dll'],
        ),
        isNull,
        reason: 'a runtime DLL copied by an earlier run is replaced',
      );
    });
  });

  test('tool argument parser', () {
    final a = ToolArgs.parse(
      ['add', '--file', 'a b.zip', '--force', '--keep=3'],
      flagNames: {'force'},
    );
    expect(a.positional, ['add']);
    expect(a['file'], 'a b.zip');
    expect(a['keep'], '3');
    expect(a.flag('force'), isTrue);
    expect(() => ToolArgs.parse(['--file']), throwsA(isA<ToolException>()));
  });
}
