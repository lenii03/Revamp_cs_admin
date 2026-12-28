import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:el_csadmin/features/updater/domain/entities/appcast_release.dart';
import 'package:el_csadmin/features/updater/domain/services/update_installer.dart';
import 'package:path/path.dart' as p;

import 'hidden_process_stub.dart' if (dart.library.ffi) 'hidden_process.dart';
import 'update_package.dart';
import 'windows_scripts.dart';
import 'windows_signature_verifier.dart';

/// In-app updater for Windows (aligned with Neo Online Trading):
/// download -> size check -> ECDSA check -> extract changed files to a
/// same-volume staging folder -> hold exclusive lock file -> start hidden
/// `.cmd` helper via Win32 `CreateProcessW` -> pre-swap `.exe`/`.dll` ->
/// terminate immediately with `TerminateProcess` -> helper moves remaining
/// files (with `robocopy` fallback), relaunches app, and cleans up.
class WindowsUpdateInstaller implements UpdateInstaller {
  static const _payloadFolderName = 'payload';

  final Dio _dio;
  final WindowsSignatureVerifier? _verifier;

  /// `%TEMP%\cs_admin_update`
  final Directory baseDir;
  CancelToken? _cancelToken;
  RandomAccessFile? _applyLockHandle;

  WindowsUpdateInstaller({
    required WindowsSignatureVerifier? verifier,
    required this.baseDir,
    Dio? dio,
  }) : _verifier = verifier,
       _dio =
           dio ??
           Dio(
             BaseOptions(
               connectTimeout: const Duration(seconds: 10),
               receiveTimeout: const Duration(minutes: 5),
             ),
           );

  static Directory defaultBaseDir() => Directory(
    '${Directory.systemTemp.path}${Platform.pathSeparator}'
    '${WindowsScripts.appSlug}_update',
  );

  /// Ends the current process immediately via Win32 `TerminateProcess` so the
  /// exclusive lock file and loaded binaries are released within milliseconds.
  static Never terminateApp() => terminateCurrentProcessImmediately(0);

  @override
  String get platform => 'windows';

  @override
  Future<String> download(
    AppcastRelease release, {
    void Function(int received, int total)? onProgress,
  }) async {
    final verifier = _verifier;
    final signature = release.ecdsaSignature;
    if (verifier == null) {
      throw const UpdateInstallException(
        UpdateFailureKind.verify,
        'update public key is missing',
      );
    }
    if (signature == null || signature.isEmpty) {
      throw const UpdateInstallException(
        UpdateFailureKind.verify,
        'release has no ecdsaSignature',
      );
    }

    final dir = Directory(
      _join(baseDir.path, sanitizeFileName(release.version.full)),
    );
    await dir.create(recursive: true);
    final file = File(_join(dir.path, fileNameFor(release.downloadUrl)));
    final expected = release.sizeInBytes;

    if (await file.exists() &&
        (expected <= 0 || await file.length() == expected) &&
        await verifier.verify(file, signature)) {
      WLog.info(
        name: LogId.updater,
        description: 'Reusing verified download ${release.version}',
      );
      return file.path;
    }

    final part = File('${file.path}.part');
    final token = CancelToken();
    _cancelToken = token;
    try {
      await _dio.downloadUri(
        release.downloadUrl,
        part.path,
        cancelToken: token,
        deleteOnError: true,
        onReceiveProgress: (received, total) =>
            onProgress?.call(received, total > 0 ? total : expected),
      );
    } on DioException catch (e) {
      await _deleteQuietly(part);
      if (CancelToken.isCancel(e)) throw const UpdateCancelledException();
      throw UpdateInstallException(
        UpdateFailureKind.download,
        'download failed: ${e.type.name} ${e.message ?? ''}'.trim(),
      );
    } finally {
      if (identical(_cancelToken, token)) _cancelToken = null;
    }

    try {
      final actual = await part.length();
      if (expected > 0 && actual != expected) {
        throw UpdateInstallException(
          UpdateFailureKind.download,
          'size mismatch: expected $expected, got $actual',
        );
      }
      if (!await verifier.verify(part, signature)) {
        throw const UpdateInstallException(
          UpdateFailureKind.verify,
          'signature is not valid',
        );
      }
      if (await file.exists()) await file.delete();
      await part.rename(file.path);
      return file.path;
    } catch (_) {
      await _deleteQuietly(part);
      rethrow;
    }
  }

  @override
  void cancelDownload() => _cancelToken?.cancel('cancelled by user');

  /// Unpacks changed files into a same-volume staging folder, acquires an
  /// exclusive lock file, starts the hidden `.cmd` helper, and pre-swaps
  /// binaries while the app is still open.
  @override
  Future<void> launch(String file, AppcastRelease release) async {
    final app = Platform.resolvedExecutable;
    final appDir = WindowsScripts.stripTrailingSeparators(
      p.windows.dirname(app),
    );
    final tempRoot = Directory.systemTemp.path;
    final logPath = p.join(tempRoot, WindowsScripts.logName);
    final runId = '${pid}_${DateTime.now().millisecondsSinceEpoch}';
    final scriptFile = File(
      p.join(tempRoot, '${WindowsScripts.appSlug}_apply_$runId.cmd'),
    );

    if (!file.toLowerCase().endsWith('.zip')) {
      final content = WindowsScripts.runInstaller(
        installerPath: file,
        arguments: release.installerArguments ?? '',
        appPath: app,
        appPid: pid,
        logPath: logPath,
      );
      await scriptFile.writeAsString(content, flush: true);
      final helperPid = startHiddenCmdScript(
        scriptFile.path,
        workingDir: tempRoot,
      );
      WLog.info(
        name: LogId.updater,
        description:
            'Update installer helper started (pid $helperPid) for ${release.version}',
      );
      return;
    }

    final stagingRoot = await _resolveStagingRoot(appDir, tempRoot);
    final payloadDir = p.join(stagingRoot, _payloadFolderName);
    final stagedRelativePaths = await UpdatePackage.extract(
      zipPath: file,
      targetDir: payloadDir,
      exeName: p.windows.basename(app),
      appDir: appDir,
    );
    final existingTargetPaths = <String>{
      for (final rel in stagedRelativePaths)
        if (await File(p.joinAll([appDir, ...rel.split(r'\')])).exists()) rel,
    };
    final useSameVolumeMove = UpdatePackage.isSameVolume(payloadDir, appDir);

    final lockFile = File(
      p.join(tempRoot, '${WindowsScripts.appSlug}_update_$runId.lock'),
    );
    await _releaseApplyLock();
    await lockFile.parent.create(recursive: true);

    try {
      final lockHandle = await lockFile.open(mode: FileMode.write);
      await lockHandle.lock(FileLock.exclusive);
      _applyLockHandle = lockHandle;

      final content = WindowsScripts.applyFiles(
        appPid: pid,
        stageDir: payloadDir,
        stagingRoot: stagingRoot,
        appDir: appDir,
        appPath: app,
        logPath: logPath,
        runId: runId,
        lockFilePath: lockFile.path,
        useSameVolumeMove: useSameVolumeMove,
        stagedRelativePaths: stagedRelativePaths,
        existingTargetPaths: existingTargetPaths,
        requiredFiles: UpdatePackage.requiredFiles,
      );

      await scriptFile.parent.create(recursive: true);
      await scriptFile.writeAsString(content, flush: true);

      final helperPid = startHiddenCmdScript(
        scriptFile.path,
        workingDir: tempRoot,
      );
      WLog.info(
        name: LogId.updater,
        description:
            'Update helper started (pid $helperPid) for ${release.version} '
            '(${stagedRelativePaths.length} changed files)',
      );
    } catch (_) {
      await _releaseApplyLock(deleteFile: lockFile);
      await _deleteQuietly(scriptFile);
      rethrow;
    }

    // Pre-swap .exe/.dll while the app is still open so antivirus scans happen
    // before exit; any file that cannot be swapped stays staged for the script.
    if (useSameVolumeMove) {
      await preSwapBinaries(
        payloadDir: payloadDir,
        appDir: appDir,
        runId: runId,
        stagedRelativePaths: stagedRelativePaths,
      );
    }
  }

  /// Moves staged `.exe` and `.dll` files into [appDir] while the app is still
  /// running by renaming each installed binary aside to a `.update-old` backup.
  static Future<int> preSwapBinaries({
    required String payloadDir,
    required String appDir,
    required String runId,
    required List<String> stagedRelativePaths,
  }) async {
    var swappedCount = 0;
    for (final rel in stagedRelativePaths) {
      if (!WindowsScripts.isPreSwapCandidate(rel)) continue;
      final segments = rel.replaceAll('/', r'\').split(r'\');
      final staged = File(p.joinAll([payloadDir, ...segments]));
      final targetPath = p.joinAll([appDir, ...segments]);
      final target = File(targetPath);
      final backupPath = WindowsScripts.preSwapBackupPath(targetPath, runId);
      var isMovedAside = false;
      try {
        if (await target.exists()) {
          await target.rename(backupPath);
          isMovedAside = true;
        } else {
          await target.parent.create(recursive: true);
        }
        await staged.rename(targetPath);
        swappedCount++;
      } on FileSystemException {
        if (isMovedAside && !await target.exists()) {
          try {
            await File(backupPath).rename(targetPath);
          } on FileSystemException {
            // The apply script will still move the staged file into place.
          }
        }
      }
    }
    return swappedCount;
  }

  @override
  Future<void> cleanup() async {
    try {
      if (await baseDir.exists()) await baseDir.delete(recursive: true);
    } catch (e) {
      WLog.info(name: LogId.updater, description: 'Cleanup skipped ($e)');
    }

    final appDir = WindowsScripts.stripTrailingSeparators(
      p.windows.dirname(Platform.resolvedExecutable),
    );
    final tempRoot = Directory.systemTemp.path;
    final stagingDirs = [
      p.join(tempRoot, '${WindowsScripts.appSlug}_update_staging'),
      p.join(appDir, '.${WindowsScripts.appSlug}_update_staging'),
    ];
    for (final path in stagingDirs) {
      try {
        final dir = Directory(path);
        if (await dir.exists()) await dir.delete(recursive: true);
      } catch (_) {}
    }

    await _deletePreSwapBackups(appDir);
  }

  static Future<String> _resolveStagingRoot(
    String appDir,
    String tempRoot,
  ) async {
    final tempStaging = p.join(
      tempRoot,
      '${WindowsScripts.appSlug}_update_staging',
    );
    if (UpdatePackage.isSameVolume(appDir, tempRoot)) {
      return tempStaging;
    }
    final localStaging = p.join(
      appDir,
      '.${WindowsScripts.appSlug}_update_staging',
    );
    try {
      await Directory(localStaging).create(recursive: true);
      return localStaging;
    } on FileSystemException {
      return tempStaging;
    }
  }

  static Future<void> _deletePreSwapBackups(String appDirPath) async {
    try {
      final appDir = Directory(appDirPath);
      if (!await appDir.exists()) return;
      await for (final entity in appDir.list(
        recursive: true,
        followLinks: false,
      )) {
        if (entity is File &&
            entity.path.endsWith(WindowsScripts.preSwapBackupExtension)) {
          try {
            await entity.delete();
          } on FileSystemException {
            // Still in use; a later check tries again.
          }
        }
      }
    } on FileSystemException {
      // Harmless.
    }
  }

  Future<void> _releaseApplyLock({File? deleteFile}) async {
    final handle = _applyLockHandle;
    _applyLockHandle = null;
    if (handle != null) {
      try {
        await handle.unlock();
      } catch (_) {}
      try {
        await handle.close();
      } catch (_) {}
    }
    if (deleteFile != null) {
      await _deleteQuietly(deleteFile);
    }
  }

  /// File name from the last URL segment, safe for Windows.
  static String fileNameFor(Uri url) {
    final segments = url.pathSegments.where((s) => s.isNotEmpty);
    final name = segments.isEmpty ? '' : sanitizeFileName(segments.last);
    return name.isEmpty || name == '.' || name == '..' ? 'update.zip' : name;
  }

  static String sanitizeFileName(String input) =>
      input.replaceAll(RegExp(r'[^A-Za-z0-9._+\-]'), '_');

  static String _join(String a, String b) => '$a${Platform.pathSeparator}$b';

  static Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }
}
