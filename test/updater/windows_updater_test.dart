// Windows-only tests: real openssl signatures, OLT-aligned staging/pre-swap,
// per-file backup + automatic rollback, and the .cmd helper.
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:el_csadmin/features/updater/data/windows/ecdsa_p256.dart';
import 'package:el_csadmin/features/updater/data/windows/hidden_process.dart';
import 'package:el_csadmin/features/updater/data/windows/update_package.dart';
import 'package:el_csadmin/features/updater/data/windows/windows_scripts.dart';
import 'package:el_csadmin/features/updater/data/windows/windows_signature_verifier.dart';
import 'package:el_csadmin/features/updater/data/windows/windows_update_installer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../../tool/src/appcast_tool.dart';
import '../../tool/src/tool_io.dart';

void main() {
  final skip = Platform.isWindows ? false : 'Windows only';
  late Directory tmp;

  // A folder name with characters that are special in a .cmd file.
  setUp(
    () => tmp = Directory.systemTemp.createTempSync("updater 5% & it's (é) "),
  );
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
    'openssl signature verifies',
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
      );
      expect(await verifier.verify(file, signature), isTrue);

      file.writeAsBytesSync([1, 2, 3], mode: FileMode.append);
      expect(await verifier.verify(file, signature), isFalse);
      expect(await verifier.verify(file, 'bm90LWRlcg=='), isFalse);
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 2)),
  );

  // --- unpack + apply on a fake app folder --------------------------------
  // The fake exe is a copy of hostname.exe: harmless when relaunched. Its name
  // differs from the real app, so a running CS Admin is never touched.
  const exeName = 'cs_admin_update_test.exe';
  final hostname =
      '${Platform.environment['SystemRoot'] ?? r'C:\Windows'}'
      r'\System32\hostname.exe';

  String read(Directory app, String name) {
    final f = File('${app.path}\\$name');
    return f.existsSync() ? f.readAsStringSync() : '(missing)';
  }

  Directory oldApp() {
    final dir = Directory('${tmp.path}\\CS Admin');
    Directory('${dir.path}\\data').createSync(recursive: true);
    File(hostname).copySync('${dir.path}\\$exeName');
    for (final name in ['flutter_windows.dll', r'data\app.so', 'version.txt']) {
      File('${dir.path}\\$name').writeAsStringSync('old');
    }
    // The CS log lives next to the exe and must survive the update untouched.
    File('${dir.path}\\csLog.csv').writeAsStringSync('old log');
    return dir;
  }

  String zipOf(Map<String, String> files, {String folder = ''}) {
    final archive = Archive()
      ..addFile(
        ArchiveFile.bytes('$folder$exeName', File(hostname).readAsBytesSync()),
      );
    files.forEach(
      (name, text) => archive.addFile(ArchiveFile.string(name, text)),
    );
    final zip = File('${tmp.path}\\update.zip')
      ..writeAsBytesSync(ZipEncoder().encode(archive));
    return zip.path;
  }

  Map<String, String> newFiles([String folder = '']) => {
    '${folder}flutter_windows.dll': 'new',
    '${folder}data/app.so': 'new',
    '${folder}version.txt': 'new',
  };

  Future<
    ({
      String stagingRoot,
      String payloadDir,
      List<String> stagedPaths,
      Set<String> existingTargets,
    })
  >
  unpack(String zip, Directory app) async {
    final stagingRoot = p.join(tmp.path, 'cs_admin_update_staging');
    final payloadDir = p.join(stagingRoot, 'payload');
    final stagedPaths = await UpdatePackage.extract(
      zipPath: zip,
      targetDir: payloadDir,
      exeName: exeName,
      appDir: app.path,
    );
    final existingTargets = <String>{
      for (final rel in stagedPaths)
        if (File(p.joinAll([app.path, ...rel.split(r'\')])).existsSync()) rel,
    };
    return (
      stagingRoot: stagingRoot,
      payloadDir: payloadDir,
      stagedPaths: stagedPaths,
      existingTargets: existingTargets,
    );
  }

  /// Runs the helper hidden, like the app does, and waits for `Update finished`.
  Future<({String log, File script})> runHelper({
    required Directory app,
    required String stagingRoot,
    required String payloadDir,
    required List<String> stagedPaths,
    Set<String>? existingTargets,
    List<String> requiredFiles = UpdatePackage.requiredFiles,
    int appPid = 999999,
    String runId = 'test_1',
    String? lockFilePath,
    bool useSameVolumeMove = true,
  }) async {
    final log = File('${tmp.path}\\update.log');
    final work = Directory('${tmp.path}\\work')..createSync(recursive: true);
    final script = File('${work.path}\\cs_admin_apply_$runId.cmd')
      ..writeAsStringSync(
        WindowsScripts.applyFiles(
          appPid: appPid,
          stageDir: payloadDir,
          stagingRoot: stagingRoot,
          appDir: app.path,
          appPath: '${app.path}\\$exeName',
          logPath: log.path,
          runId: runId,
          lockFilePath: lockFilePath,
          useSameVolumeMove: useSameVolumeMove,
          stagedRelativePaths: stagedPaths,
          existingTargetPaths: existingTargets,
          requiredFiles: requiredFiles,
        ),
      );
    expect(
      startHiddenCmdScript(script.path, workingDir: work.path),
      greaterThan(0),
    );
    for (var i = 0; i < 400; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      if (!log.existsSync()) continue;
      final text = log.readAsStringSync();
      if (text.contains('=== Update finished ===')) {
        // Give the trailing self-delete a moment to finish.
        await Future<void>.delayed(const Duration(milliseconds: 200));
        return (log: text, script: script);
      }
    }
    fail(
      'helper did not finish: ${log.existsSync() ? log.readAsStringSync() : 'no log'}',
    );
  }

  void expectNoBackupLeftovers(Directory app) {
    final leftovers = app
        .listSync(recursive: true)
        .where(
          (e) => e.path.endsWith(WindowsScripts.preSwapBackupExtension),
        )
        .toList();
    expect(leftovers, isEmpty, reason: 'backup files should be cleaned up');
  }

  test(
    'applies update with lock file, pre-swaps binaries, keeps csLog.csv, and cleans up',
    () async {
      final app = oldApp();
      final staged = await unpack(zipOf(newFiles()), app);

      // Same exe bytes -> exe skipped; 3 changed files staged.
      expect(staged.stagedPaths, [
        r'data\app.so',
        'flutter_windows.dll',
        'version.txt',
      ]);

      final lockFile = File('${tmp.path}\\cs_admin_update_lock1.lock');
      final lockHandle = await lockFile.open(mode: FileMode.write);
      await lockHandle.lock(FileLock.exclusive);

      final running = runHelper(
        app: app,
        stagingRoot: staged.stagingRoot,
        payloadDir: staged.payloadDir,
        stagedPaths: staged.stagedPaths,
        existingTargets: staged.existingTargets,
        runId: 'lock1',
        lockFilePath: lockFile.path,
      );

      // Pre-swap .dll while the lock is still held, like the running app does.
      final preSwapped = await WindowsUpdateInstaller.preSwapBinaries(
        payloadDir: staged.payloadDir,
        appDir: app.path,
        runId: 'lock1',
        stagedRelativePaths: staged.stagedPaths,
      );
      expect(preSwapped, 1);
      expect(read(app, 'flutter_windows.dll'), 'new');
      expect(read(app, 'version.txt'), 'old');

      // Release the lock (simulating TerminateProcess).
      await lockHandle.unlock();
      await lockHandle.close();

      final result = await running;
      expect(result.log, contains('Parent exit detected after'));
      expect(result.log, contains('1 swapped before exit'));
      expect(
        result.log,
        contains('Update files applied and verified successfully.'),
      );
      expect(result.log, contains('Relaunching:'));
      expect(read(app, 'version.txt'), 'new', reason: result.log);
      expect(read(app, 'flutter_windows.dll'), 'new', reason: result.log);
      expect(read(app, r'data\app.so'), 'new', reason: result.log);
      expect(read(app, 'csLog.csv'), 'old log', reason: 'csLog.csv is kept');

      // Staging, lock file, all .update-old backups, and script are cleaned up.
      expect(Directory(staged.stagingRoot).existsSync(), isFalse);
      expect(lockFile.existsSync(), isFalse);
      expectNoBackupLeftovers(app);
      expect(result.script.existsSync(), isFalse);
    },
    skip: skip,
  );

  test(
    'rolls back when antivirus quarantines a pre-swapped binary and removes new files',
    () async {
      final app = oldApp();
      final files = {...newFiles(), 'new_plugin.dll': 'brand new'};
      final staged = await unpack(zipOf(files), app);

      final lockFile = File('${tmp.path}\\cs_admin_update_rb1.lock');
      final lockHandle = await lockFile.open(mode: FileMode.write);
      await lockHandle.lock(FileLock.exclusive);

      final running = runHelper(
        app: app,
        stagingRoot: staged.stagingRoot,
        payloadDir: staged.payloadDir,
        stagedPaths: staged.stagedPaths,
        existingTargets: staged.existingTargets,
        runId: 'rb1',
        lockFilePath: lockFile.path,
      );

      // Pre-swap both flutter_windows.dll (existing) and new_plugin.dll (new).
      final preSwapped = await WindowsUpdateInstaller.preSwapBinaries(
        payloadDir: staged.payloadDir,
        appDir: app.path,
        runId: 'rb1',
        stagedRelativePaths: staged.stagedPaths,
      );
      expect(preSwapped, 2);

      // Simulate aggressive AV quarantining the newly pre-swapped DLL.
      File('${app.path}\\flutter_windows.dll').deleteSync();

      await lockHandle.unlock();
      await lockHandle.close();

      final result = await running;
      expect(result.log, contains('Staged or pre-swapped file missing'));
      expect(result.log, contains('Rolling back update to previous version'));
      expect(result.log, contains('Previous version restored.'));
      expect(result.log, contains('Relaunching:'));
      expect(read(app, 'flutter_windows.dll'), 'old', reason: result.log);
      expect(read(app, r'data\app.so'), 'old', reason: result.log);
      expect(read(app, 'version.txt'), 'old', reason: result.log);
      expect(read(app, 'csLog.csv'), 'old log');
      expect(File('${app.path}\\new_plugin.dll').existsSync(), isFalse);
      expect(Directory(staged.stagingRoot).existsSync(), isFalse);
      expectNoBackupLeftovers(app);
    },
    skip: skip,
  );

  test(
    'rolls back pre-swapped binaries when a staged file disappears before apply',
    () async {
      final app = oldApp();
      final staged = await unpack(zipOf(newFiles()), app);

      final lockFile = File('${tmp.path}\\cs_admin_update_rb2.lock');
      final lockHandle = await lockFile.open(mode: FileMode.write);
      await lockHandle.lock(FileLock.exclusive);

      final running = runHelper(
        app: app,
        stagingRoot: staged.stagingRoot,
        payloadDir: staged.payloadDir,
        stagedPaths: staged.stagedPaths,
        existingTargets: staged.existingTargets,
        runId: 'rb2',
        lockFilePath: lockFile.path,
      );

      await WindowsUpdateInstaller.preSwapBinaries(
        payloadDir: staged.payloadDir,
        appDir: app.path,
        runId: 'rb2',
        stagedRelativePaths: staged.stagedPaths,
      );
      // Simulate AV removing data\app.so from staging after extraction.
      File('${staged.payloadDir}\\data\\app.so').deleteSync();

      await lockHandle.unlock();
      await lockHandle.close();

      final result = await running;
      expect(result.log, contains('Staged file missing'));
      expect(result.log, contains('Previous version restored.'));
      expect(read(app, 'flutter_windows.dll'), 'old', reason: result.log);
      expect(read(app, r'data\app.so'), 'old', reason: result.log);
      expect(read(app, 'version.txt'), 'old', reason: result.log);
      expect(read(app, 'csLog.csv'), 'old log');
      expectNoBackupLeftovers(app);
    },
    skip: skip,
  );

  test(
    'rolls back after robocopy when post-update verification fails',
    () async {
      final app = oldApp();
      final files = {...newFiles(), 'added.txt': 'brand new'};
      final staged = await unpack(zipOf(files), app);

      // Force cross-volume robocopy path and add a missing required file to
      // trigger post-apply verification failure & rollback.
      final result = await runHelper(
        app: app,
        stagingRoot: staged.stagingRoot,
        payloadDir: staged.payloadDir,
        stagedPaths: staged.stagedPaths,
        existingTargets: staged.existingTargets,
        requiredFiles: [...UpdatePackage.requiredFiles, 'missing_by_av.dll'],
        runId: 'rb_robo',
        useSameVolumeMove: false,
      );

      expect(result.log, contains('robocopy exit code:'));
      expect(result.log, contains('Post-update verification failed'));
      expect(result.log, contains('Previous version restored.'));
      expect(read(app, 'flutter_windows.dll'), 'old', reason: result.log);
      expect(read(app, r'data\app.so'), 'old', reason: result.log);
      expect(read(app, 'version.txt'), 'old', reason: result.log);
      expect(read(app, 'csLog.csv'), 'old log');
      expect(File('${app.path}\\added.txt').existsSync(), isFalse);
      expect(Directory(staged.stagingRoot).existsSync(), isFalse);
      expectNoBackupLeftovers(app);
    },
    skip: skip,
  );

  test('retries moving a locked target file until released', () async {
    final app = oldApp();
    final staged = await unpack(zipOf(newFiles()), app);

    // Keep version.txt open briefly to force backup/move retries.
    final lock = File('${app.path}\\version.txt').openSync();
    final running = runHelper(
      app: app,
      stagingRoot: staged.stagingRoot,
      payloadDir: staged.payloadDir,
      stagedPaths: staged.stagedPaths,
      existingTargets: staged.existingTargets,
      runId: 'retry1',
    );
    await Future<void>.delayed(const Duration(seconds: 2));
    expect(read(app, 'version.txt'), 'old');
    lock.closeSync();

    final result = await running;
    expect(
      result.log,
      contains('Update files applied and verified successfully.'),
    );
    expect(read(app, 'version.txt'), 'new', reason: result.log);
    expect(read(app, 'csLog.csv'), 'old log');
    expect(Directory(staged.stagingRoot).existsSync(), isFalse);
    expectNoBackupLeftovers(app);
  }, skip: skip);

  test(
    'waits until the app process has closed when no lock file is set',
    () async {
      final app = oldApp();
      final staged = await unpack(zipOf(newFiles()), app);
      final process = await Process.start('ping', ['-n', '30', '127.0.0.1']);
      final running = runHelper(
        app: app,
        stagingRoot: staged.stagingRoot,
        payloadDir: staged.payloadDir,
        stagedPaths: staged.stagedPaths,
        existingTargets: staged.existingTargets,
        appPid: process.pid,
        runId: 'pid1',
      );
      await Future<void>.delayed(const Duration(seconds: 3));
      expect(read(app, 'version.txt'), 'old');
      process.kill();
      final result = await running;
      expect(read(app, 'version.txt'), 'new', reason: result.log);
      expectNoBackupLeftovers(app);
    },
    skip: skip,
  );

  test('unpacks a package with a wrapper folder', () async {
    final app = oldApp();
    final staged = await unpack(zipOf(newFiles('App/'), folder: 'App/'), app);
    expect(read(Directory(staged.payloadDir), 'version.txt'), 'new');
    expect(read(Directory(staged.payloadDir), r'data\app.so'), 'new');
  }, skip: skip);

  test('rejects incomplete and unsafe packages, nothing is left', () async {
    final app = oldApp();
    final stagingRoot = p.join(tmp.path, 'cs_admin_update_staging');
    final payloadDir = p.join(stagingRoot, 'payload');
    final bad = [
      newFiles()..remove('flutter_windows.dll'),
      {...newFiles(), '../evil.txt': 'x'},
      {...newFiles(), 'C:/evil.txt': 'x'},
    ];
    for (final files in bad) {
      await expectLater(unpack(zipOf(files), app), throwsFormatException);
      expect(Directory(payloadDir).existsSync(), isFalse);
    }
    expect(File('${tmp.path}\\evil.txt').existsSync(), isFalse);
    expect(read(app, 'version.txt'), 'old');
  }, skip: skip);

  test('installer arguments cannot add commands', () {
    String build(String arguments) => WindowsScripts.runInstaller(
      installerPath: r'C:\t\setup.exe',
      arguments: arguments,
      appPath: r'C:\a\cs_admin.exe',
      appPid: 1,
      logPath: r'C:\t\u.log',
    );
    expect(build('/VERYSILENT /DIR="C:\\My App"'), contains('/VERYSILENT'));
    for (final bad in ['/S & calc', '/S | calc', '%PATH%', '/S\r\ncalc']) {
      expect(() => build(bad), throwsFormatException);
    }
  });

  test('file names from the download address are safe', () {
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
