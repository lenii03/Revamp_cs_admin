import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:el_csadmin/app_config/app_config.dart';
import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:flutter/services.dart';
import 'package:pointycastle/export.dart' as pc;

import 'ecdsa_p256.dart';

/// Verifies update packages (SHA-256, ECDSA P-256) with the public key in
/// `assets/update/windows_update_pub.pem`. Runs inside the app: no helper
/// process or script is needed.
class WindowsSignatureVerifier {
  static const assetPath = 'assets/update/windows_update_pub.pem';

  final EcdsaP256PublicKey publicKey;

  const WindowsSignatureVerifier(this.publicKey);

  /// Null when the asset is missing or invalid: every update is then
  /// rejected.
  static Future<WindowsSignatureVerifier?> load({
    AssetBundle? bundle,
    String? publicKeyAssetPath,
  }) async {
    try {
      final path = publicKeyAssetPath ?? AppConfig.windowsUpdatePublicKeyAsset;
      final pem = await (bundle ?? rootBundle).loadString(path);
      return WindowsSignatureVerifier(EcdsaP256PublicKey.fromPem(pem));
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
    final Uint8List raw;
    try {
      raw = EcdsaSignatureCodec.derToRaw(
        base64Decode(derBase64Signature.trim()),
      );
    } on FormatException catch (e) {
      WLog.error(
        name: LogId.updater,
        description: 'Bad signature format: ${e.message}',
      );
      return false;
    }
    try {
      return await _verifyInIsolate(file.path, publicKey.x, publicKey.y, raw);
    } catch (e) {
      WLog.error(
        name: LogId.updater,
        description: 'Signature check failed: $e',
      );
      return false;
    }
  }

  static Future<bool> _verifyInIsolate(
    String path,
    Uint8List x,
    Uint8List y,
    Uint8List raw,
  ) => Isolate.run(() async {
    final digest = await sha256.bind(File(path).openRead()).first;
    final domain = pc.ECCurve_secp256r1();
    final point = domain.curve.decodePoint([0x04, ...x, ...y]);
    // No digest is given to the signer because the input is already hashed.
    final signer = pc.ECDSASigner()
      ..init(false, pc.PublicKeyParameter(pc.ECPublicKey(point, domain)));
    return signer.verifySignature(
      Uint8List.fromList(digest.bytes),
      pc.ECSignature(_toBigInt(raw, 0), _toBigInt(raw, 32)),
    );
  });

  static BigInt _toBigInt(Uint8List bytes, int start) {
    var value = BigInt.zero;
    for (var i = start; i < start + 32; i++) {
      value = (value << 8) | BigInt.from(bytes[i]);
    }
    return value;
  }
}
