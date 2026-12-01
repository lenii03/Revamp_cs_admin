import 'dart:convert';
import 'dart:io';

import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:flutter/services.dart';

import 'ecdsa_p256.dart';
import 'windows_scripts.dart';

/// Verifies update packages with the public key in
/// `assets/update/windows_update_pub.pem`, using .NET through PowerShell
/// (no crypto package).
class WindowsSignatureVerifier {
  static const assetPath = 'assets/update/windows_update_pub.pem';

  final EcdsaP256PublicKey publicKey;
  final Directory workDir;

  WindowsSignatureVerifier(this.publicKey, {required this.workDir});

  /// Null when the asset is missing or invalid: every update is then
  /// rejected.
  static Future<WindowsSignatureVerifier?> load({
    required Directory workDir,
    AssetBundle? bundle,
  }) async {
    try {
      final pem = await (bundle ?? rootBundle).loadString(assetPath);
      return WindowsSignatureVerifier(
        EcdsaP256PublicKey.fromPem(pem),
        workDir: workDir,
      );
    } catch (e) {
      WLog.error(
        name: LogId.updater,
        description:
            'Update public key not available ($e); updates are disabled',
      );
      return null;
    }
  }

  /// True when [derBase64Signature] (openssl DER, base64) signs [file].
  Future<bool> verify(File file, String derBase64Signature) async {
    final String raw;
    try {
      raw = EcdsaSignatureCodec.derBase64ToRawBase64(derBase64Signature);
    } on FormatException catch (e) {
      WLog.error(
        name: LogId.updater,
        description: 'Bad signature format: ${e.message}',
      );
      return false;
    }
    await workDir.create(recursive: true);
    final script = File(
      '${workDir.path}${Platform.pathSeparator}${WindowsScripts.verifyScriptName}',
    );
    await script.writeAsString(WindowsScripts.verifySignature, flush: true);
    final result = await Process.run('powershell.exe', [
      '-NoProfile',
      '-NonInteractive',
      '-ExecutionPolicy',
      'Bypass',
      '-File',
      script.path,
      '-Path',
      file.path,
      '-X',
      _b64(publicKey.x),
      '-Y',
      _b64(publicKey.y),
      '-Signature',
      raw,
    ]);
    final output = '${result.stdout}'.trim();
    if (result.exitCode != 0) {
      WLog.error(
        name: LogId.updater,
        description:
            'Signature check: powershell exited with ${result.exitCode}: '
            '${'${result.stderr}'.trim()}',
      );
    }
    return result.exitCode == 0 && output.split(RegExp(r'\s+')).last == 'VALID';
  }

  static String _b64(List<int> bytes) => base64Encode(bytes);
}
