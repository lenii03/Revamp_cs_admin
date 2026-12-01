import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:el_csadmin/features/updater/domain/entities/appcast_release.dart';
import 'package:el_csadmin/features/updater/domain/services/update_installer.dart';

import 'windows_scripts.dart';
import 'windows_signature_verifier.dart';

/// In-app updater for Windows: download -> size check -> ECDSA check ->
/// hidden helper replaces the app folder -> app relaunches.
class WindowsUpdateInstaller implements UpdateInstaller {
  /// Files in the app folder that survive an update (copied into the new
  /// folder before the swap).
  static const keepFiles = ['csLog.csv'];

  final Dio _dio;
  final WindowsSignatureVerifier? _verifier;

  /// `%TEMP%\cs_admin_update`
  final Directory baseDir;
  CancelToken? _cancelToken;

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

  @override
  Future<void> launch(String file, AppcastRelease release) async {
    final dir = File(file).parent;
    final script = File(_join(dir.path, WindowsScripts.applyScriptName));
    final config = File(_join(dir.path, WindowsScripts.applyConfigName));
    await script.writeAsString(
      WindowsScripts.applyUpdate,
      encoding: ascii,
      flush: true,
    );
    // Dart writes UTF-8 without BOM, which ConvertFrom-Json reads fine.
    await config.writeAsString(
      jsonEncode({
        'installer': file,
        'arguments': release.installerArguments ?? '',
        'app': Platform.resolvedExecutable,
        'appPid': pid,
        'keepFiles': keepFiles,
      }),
      flush: true,
    );
    final helperPid = await startHiddenScript(script);
    WLog.info(
      name: LogId.updater,
      description:
          'Update helper started (pid $helperPid) for ${release.version}',
    );
  }

  /// Starts [script] hidden through a PowerShell relay and returns the
  /// helper's process id. Throws when it did not start.
  static Future<int> startHiddenScript(File script) async {
    final result = await Process.run('powershell.exe', [
      '-NoProfile',
      '-NonInteractive',
      '-ExecutionPolicy',
      'Bypass',
      '-EncodedCommand',
      WindowsScripts.encodeCommand(WindowsScripts.relayCommand(script.path)),
    ]);
    final started = int.tryParse('${result.stdout}'.trim());
    if (result.exitCode != 0 || started == null || started <= 0) {
      throw ProcessException(
        'powershell.exe',
        const [],
        'update helper did not start',
        result.exitCode,
      );
    }
    return started;
  }

  @override
  Future<void> cleanup() async {
    try {
      if (await baseDir.exists()) await baseDir.delete(recursive: true);
    } catch (e) {
      WLog.info(name: LogId.updater, description: 'Cleanup skipped ($e)');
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
