// Windows-only tests: real openssl signatures checked by the PowerShell/.NET
// verifier, and the hidden helper relay.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:el_csadmin/features/updater/data/windows/ecdsa_p256.dart';
import 'package:el_csadmin/features/updater/data/windows/windows_scripts.dart';
import 'package:el_csadmin/features/updater/data/windows/windows_signature_verifier.dart';
import 'package:el_csadmin/features/updater/data/windows/windows_update_installer.dart';

import '../../tool/src/appcast_tool.dart';
import '../../tool/src/tool_io.dart';

void main() {
  final skip = Platform.isWindows ? false : 'Windows only';
  late Directory tmp;

  setUp(() => tmp = Directory.systemTemp.createTempSync("updater test it's"));
  tearDown(() {
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  String? openssl() {
    try {
      return findOpenssl();
    } on ToolException {
      return null;
    }
  }

  test(
    'openssl signature verifies with the .NET verifier',
    () async {
      final exe = openssl();
      if (exe == null) {
        markTestSkipped('openssl not available');
        return;
      }
      final priv = '${tmp.path}\\priv.pem';
      final pub = '${tmp.path}\\pub.pem';
      runChecked(exe, [
        'genpkey',
        '-algorithm',
        'EC',
        '-pkeyopt',
        'ec_paramgen_curve:P-256',
        '-out',
        priv,
      ]);
      runChecked(exe, ['pkey', '-in', priv, '-pubout', '-out', pub]);
      final file = File('${tmp.path}\\package.zip')
        ..writeAsBytesSync(List.generate(5000, (i) => i % 251));

      final signature = AppcastTool(
        Directory.current,
      ).signWindows(file, key: priv, publicKey: pub, openssl: exe);
      final verifier = WindowsSignatureVerifier(
        EcdsaP256PublicKey.fromPem(File(pub).readAsStringSync()),
        workDir: Directory('${tmp.path}\\work'),
      );
      expect(await verifier.verify(file, signature), isTrue);

      file.writeAsBytesSync([1, 2, 3], mode: FileMode.append);
      expect(await verifier.verify(file, signature), isFalse);
      expect(await verifier.verify(file, 'bm90LWRlcg=='), isFalse);
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'relay starts a hidden script and returns its pid',
    () async {
      final marker = File('${tmp.path}\\marker.txt');
      final script = File('${tmp.path}\\helper.ps1')
        ..writeAsStringSync(
          "Set-Content -LiteralPath (Join-Path \$PSScriptRoot 'marker.txt') "
          "-Value 'ran'\n",
        );
      final pid = await WindowsUpdateInstaller.startHiddenScript(script);
      expect(pid, greaterThan(0));
      for (var i = 0; i < 100 && !marker.existsSync(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      expect(
        marker.existsSync(),
        isTrue,
        reason: 'the helper must keep running after the relay exits',
      );
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 1)),
  );

  // --- apply script on a fake app folder ----------------------------------
  // The fake exe is a copy of hostname.exe: harmless when relaunched.
  final hostname =
      '${Platform.environment['SystemRoot'] ?? r'C:\Windows'}'
      r'\System32\hostname.exe';

  void fakeApp(Directory dir, String version, {bool withDll = true}) {
    Directory('${dir.path}\\data').createSync(recursive: true);
    File(hostname).copySync('${dir.path}\\cs_admin.exe');
    if (withDll) {
      File('${dir.path}\\flutter_windows.dll').writeAsStringSync(version);
    }
    File('${dir.path}\\data\\app.so').writeAsStringSync(version);
    File('${dir.path}\\version.txt').writeAsStringSync(version);
  }

  Future<void> runPs(String command, [Map<String, String>? env]) async {
    final r = await Process.run('powershell.exe', [
      '-NoProfile',
      '-NonInteractive',
      '-ExecutionPolicy',
      'Bypass',
      '-Command',
      command,
    ], environment: env);
    if (r.exitCode != 0) fail('powershell failed: ${r.stderr}');
  }

  /// Builds CSAdmin (old) + a zip (new) and runs the apply script.
  /// [lockSeconds] keeps the old exe open (like a closing process or an
  /// antivirus scan) while the script runs.
  Future<Directory> applyUpdate({
    bool newHasDll = true,
    int lockSeconds = 0,
  }) async {
    final app = Directory('${tmp.path}\\CSAdmin');
    fakeApp(app, 'old');
    // The CS log lives next to the exe and must survive the update.
    File('${app.path}\\csLog.csv').writeAsStringSync('old log');
    final pkg = Directory('${tmp.path}\\pkg');
    fakeApp(pkg, 'new', withDll: newHasDll);
    final zip = '${tmp.path}\\update.zip';
    await runPs(
      'Add-Type -AssemblyName System.IO.Compression.FileSystem; '
      r'[IO.Compression.ZipFile]::CreateFromDirectory($env:SRC, $env:ZIP)',
      {'SRC': pkg.path, 'ZIP': zip},
    );
    final work = Directory('${tmp.path}\\work')..createSync();
    final script = File('${work.path}\\${WindowsScripts.applyScriptName}')
      ..writeAsStringSync(WindowsScripts.applyUpdate);
    File('${work.path}\\${WindowsScripts.applyConfigName}').writeAsStringSync(
      '{"installer": ${_json(zip)}, "arguments": "", '
      '"app": ${_json('${app.path}\\cs_admin.exe')}, "appPid": 999999, '
      '"keepFiles": ["csLog.csv"]}',
    );

    Process? locker;
    if (lockSeconds > 0) {
      final marker = File('${tmp.path}\\locked.txt');
      locker = await Process.start(
        'powershell.exe',
        [
          '-NoProfile',
          '-Command',
          r"$f = [IO.File]::Open($env:LOCKED, 'Open', 'Read', 'Read'); "
              r"Set-Content -LiteralPath $env:MARKER -Value x; "
              'Start-Sleep -Seconds $lockSeconds; \$f.Dispose()',
        ],
        environment: {
          'LOCKED': '${app.path}\\cs_admin.exe',
          'MARKER': marker.path,
        },
      );
      for (var i = 0; i < 200 && !marker.existsSync(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      expect(marker.existsSync(), isTrue, reason: 'lock must be in place');
    }

    await Process.run(
      'powershell.exe',
      [
        '-NoProfile',
        '-NonInteractive',
        '-ExecutionPolicy',
        'Bypass',
        '-File',
        script.path,
      ],
      environment: {'TEMP': tmp.path, 'TMP': tmp.path},
    );
    await locker?.exitCode;
    return app;
  }

  String read(Directory app, String name) {
    final f = File('${app.path}\\$name');
    return f.existsSync() ? f.readAsStringSync() : '(missing)';
  }

  test(
    'apply script swaps the whole folder even while the exe is locked',
    () async {
      final app = await applyUpdate(lockSeconds: 8);
      final log = File('${tmp.path}\\cs_admin_update.log');
      final why = log.existsSync() ? log.readAsStringSync() : 'no log';
      expect(read(app, 'version.txt'), 'new', reason: why);
      expect(read(app, 'flutter_windows.dll'), 'new', reason: why);
      expect(read(app, 'data\\app.so'), 'new', reason: why);
      expect(read(app, 'csLog.csv'), 'old log', reason: 'csLog.csv is kept');
      expect(
        Directory('${app.path}\\CSAdmin.update').existsSync(),
        isFalse,
        reason: 'the new version must not end up nested in the old folder',
      );
      expect(Directory('${app.path}.update').existsSync(), isFalse);
      expect(Directory('${app.path}.previous').existsSync(), isFalse);
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'apply script keeps the old app when the package is incomplete',
    () async {
      final app = await applyUpdate(newHasDll: false);
      expect(read(app, 'version.txt'), 'old');
      expect(read(app, 'flutter_windows.dll'), 'old');
      final log = File('${tmp.path}\\cs_admin_update.log');
      expect(log.readAsStringSync(), contains('update failed'));
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test('scripts are ASCII only and relay command quotes paths', () {
    for (final s in [
      WindowsScripts.applyUpdate,
      WindowsScripts.verifySignature,
    ]) {
      expect(s.codeUnits.every((c) => c < 128), isTrue);
    }
    final cmd = WindowsScripts.relayCommand("C:\\it's here\\a.ps1");
    expect(cmd, contains("it''s here"));
    expect(
      WindowsUpdateInstaller.fileNameFor(
        Uri.parse('http://h/app/1.2.3+4/My%20App.zip'),
      ),
      'My_App.zip',
    );
    expect(
      WindowsUpdateInstaller.fileNameFor(Uri.parse('http://h/')),
      'update.zip',
    );
  });
}

String _json(String s) => jsonEncode(s);
