// Pure Dart ECDSA P-256 key management & signing helper for Windows Appcast ZIPs.

import 'dart:convert';
import 'dart:io';

/// Diagnostic status of a brand's ECDSA P-256 update signing keys.
class EcdsaKeyStatus {
  final String brandId;
  final String? privateKeyPath;
  final bool hasPrivateKey;
  final bool usesSharedPrivateKey;
  final String? publicKeyPath;
  final bool hasPublicKey;
  final bool usesSharedPublicKey;
  final String? opensslPath;

  const EcdsaKeyStatus({
    required this.brandId,
    required this.privateKeyPath,
    required this.hasPrivateKey,
    required this.usesSharedPrivateKey,
    required this.publicKeyPath,
    required this.hasPublicKey,
    required this.usesSharedPublicKey,
    required this.opensslPath,
  });

  bool get readyToSign => hasPrivateKey && hasPublicKey && opensslPath != null;

  Map<String, dynamic> toJson() => {
    'brandId': brandId,
    'privateKeyPath': privateKeyPath,
    'hasPrivateKey': hasPrivateKey,
    'usesSharedPrivateKey': usesSharedPrivateKey,
    'publicKeyPath': publicKeyPath,
    'hasPublicKey': hasPublicKey,
    'usesSharedPublicKey': usesSharedPublicKey,
    'opensslPath': opensslPath,
    'readyToSign': readyToSign,
  };
}

/// Manages ECDSA P-256 signing keys and signatures for Windows Appcast packages.
abstract final class EcdsaSigner {
  static File brandPrivateKeyFile(String brandId, {Directory? root}) {
    final base = (root ?? Directory.current).path;
    return File('$base/.release_keys/$brandId/ecdsa_priv.pem');
  }

  static File sharedPrivateKeyFile({Directory? root}) {
    final base = (root ?? Directory.current).path;
    return File('$base/.release_keys/ecdsa_priv.pem');
  }

  static File brandPublicKeyFile(String brandId, {Directory? root}) {
    final base = (root ?? Directory.current).path;
    return File('$base/app_config/brands/$brandId/update/windows_update_pub.pem');
  }

  static File activePublicKeyAsset({Directory? root}) {
    final base = (root ?? Directory.current).path;
    return File('$base/assets/update/windows_update_pub.pem');
  }

  /// Resolves the private key path: explicit override > per-brand > shared fallback.
  static ({File file, bool isShared}) resolvePrivateKey(
    String brandId, {
    String? overridePath,
    Directory? root,
  }) {
    if (overridePath != null && overridePath.trim().isNotEmpty) {
      return (file: File(overridePath.trim()), isShared: false);
    }
    final perBrand = brandPrivateKeyFile(brandId, root: root);
    if (perBrand.existsSync()) {
      return (file: perBrand, isShared: false);
    }
    final shared = sharedPrivateKeyFile(root: root);
    if (shared.existsSync()) {
      return (file: shared, isShared: true);
    }
    return (file: perBrand, isShared: false);
  }

  /// Resolves the public key path: per-brand > active asset fallback.
  static ({File file, bool isShared}) resolvePublicKey(
    String brandId, {
    Directory? root,
  }) {
    final perBrand = brandPublicKeyFile(brandId, root: root);
    if (perBrand.existsSync()) {
      return (file: perBrand, isShared: false);
    }
    final shared = activePublicKeyAsset(root: root);
    if (shared.existsSync()) {
      return (file: shared, isShared: true);
    }
    return (file: perBrand, isShared: false);
  }

  /// Locates `openssl` on PATH or common Windows installations (Git for Windows, OpenSSL).
  static String? findOpenssl([String? explicit]) {
    if (explicit != null && explicit.trim().isNotEmpty) {
      final f = File(explicit.trim());
      if (f.existsSync()) return f.path;
      return explicit.trim();
    }

    final candidates = <String>[
      'openssl',
      if (Platform.isWindows) ...[
        r'C:\Program Files\Git\usr\bin\openssl.exe',
        r'C:\Program Files\Git\mingw64\bin\openssl.exe',
        r'C:\Program Files (x86)\Git\usr\bin\openssl.exe',
        r'C:\Program Files\OpenSSL-Win64\bin\openssl.exe',
        r'C:\OpenSSL-Win64\bin\openssl.exe',
      ],
    ];

    for (final candidate in candidates) {
      if (candidate != 'openssl' && !File(candidate).existsSync()) continue;
      try {
        final result = Process.runSync(candidate, ['version']);
        if (result.exitCode == 0) {
          return candidate;
        }
      } catch (_) {}
    }
    return null;
  }

  static EcdsaKeyStatus inspect(
    String brandId, {
    String? privateKeyOverride,
    String? opensslOverride,
    Directory? root,
  }) {
    final priv = resolvePrivateKey(
      brandId,
      overridePath: privateKeyOverride,
      root: root,
    );
    final pub = resolvePublicKey(brandId, root: root);
    final openssl = findOpenssl(opensslOverride);
    return EcdsaKeyStatus(
      brandId: brandId,
      privateKeyPath: priv.file.path,
      hasPrivateKey: priv.file.existsSync(),
      usesSharedPrivateKey: priv.isShared && priv.file.existsSync(),
      publicKeyPath: pub.file.path,
      hasPublicKey: pub.file.existsSync(),
      usesSharedPublicKey: pub.isShared && pub.file.existsSync(),
      opensslPath: openssl,
    );
  }

  /// Generates a new ECDSA P-256 keypair for [brandId].
  static ({File privateKey, File publicKey}) generateBrandKeys(
    String brandId, {
    bool force = false,
    bool syncActiveAsset = false,
    String? opensslOverride,
    Directory? root,
  }) {
    final openssl = findOpenssl(opensslOverride);
    if (openssl == null) {
      throw StateError(
        'OpenSSL was not found. Install Git for Windows or OpenSSL, or pass --openssl <path>.',
      );
    }

    final priv = brandPrivateKeyFile(brandId, root: root);
    final pub = brandPublicKeyFile(brandId, root: root);

    if (priv.existsSync() && !force) {
      throw StateError(
        'Private key already exists at ${priv.path}. Installed apps trust its matching public key. Pass --force only to rotate/replace.',
      );
    }

    priv.parent.createSync(recursive: true);
    pub.parent.createSync(recursive: true);

    final genResult = Process.runSync(openssl, [
      'genpkey',
      '-algorithm',
      'EC',
      '-pkeyopt',
      'ec_paramgen_curve:P-256',
      '-out',
      priv.path,
    ]);
    if (genResult.exitCode != 0) {
      throw StateError(
        'openssl genpkey failed (exit ${genResult.exitCode}): ${genResult.stderr}',
      );
    }

    final pubResult = Process.runSync(openssl, [
      'pkey',
      '-in',
      priv.path,
      '-pubout',
      '-out',
      pub.path,
    ]);
    if (pubResult.exitCode != 0) {
      throw StateError(
        'openssl pkey failed (exit ${pubResult.exitCode}): ${pubResult.stderr}',
      );
    }

    if (syncActiveAsset) {
      final activeAsset = activePublicKeyAsset(root: root);
      activeAsset.parent.createSync(recursive: true);
      pub.copySync(activeAsset.path);
    }

    return (privateKey: priv, publicKey: pub);
  }

  /// Signs [file] with SHA-256 ECDSA P-256 (DER, base64) and immediately
  /// verifies the signature against the resolved public key.
  static String signAndVerifyFile(
    File file, {
    required String brandId,
    String? privateKeyOverride,
    String? opensslOverride,
    Directory? root,
  }) {
    if (!file.existsSync()) {
      throw StateError('Archive not found for signing: ${file.path}');
    }
    final openssl = findOpenssl(opensslOverride);
    if (openssl == null) {
      throw StateError(
        'OpenSSL was not found. Install Git for Windows or OpenSSL to sign Windows Appcast packages.',
      );
    }

    final priv = resolvePrivateKey(
      brandId,
      overridePath: privateKeyOverride,
      root: root,
    );
    if (!priv.file.existsSync()) {
      throw StateError(
        'ECDSA private key not found for brand "$brandId" (checked ${brandPrivateKeyFile(brandId, root: root).path} and ${sharedPrivateKeyFile(root: root).path}).\n'
        'Run `app_config keys generate --brand $brandId` or restore your backup private key.',
      );
    }

    final pub = resolvePublicKey(brandId, root: root);
    if (!pub.file.existsSync()) {
      throw StateError(
        'ECDSA public key not found for brand "$brandId" (${pub.file.path}).',
      );
    }

    final tmpDir = Directory.systemTemp.createTempSync('cs_admin_ecdsa_sign_');
    try {
      final sigFile = File('${tmpDir.path}${Platform.pathSeparator}package.sig');
      final signRes = Process.runSync(openssl, [
        'dgst',
        '-sha256',
        '-sign',
        priv.file.path,
        '-out',
        sigFile.path,
        file.path,
      ]);
      if (signRes.exitCode != 0 || !sigFile.existsSync()) {
        throw StateError(
          'openssl dgst -sign failed (exit ${signRes.exitCode}): ${signRes.stderr}',
        );
      }

      final verifyRes = Process.runSync(openssl, [
        'dgst',
        '-sha256',
        '-verify',
        pub.file.path,
        '-signature',
        sigFile.path,
        file.path,
      ]);
      if (verifyRes.exitCode != 0 ||
          !'${verifyRes.stdout}'.contains('Verified OK')) {
        throw StateError(
          'ECDSA signature verification failed against ${pub.file.path}. '
          'Private key (${priv.file.path}) does not match the bundled public key!',
        );
      }

      return base64Encode(sigFile.readAsBytesSync());
    } finally {
      if (tmpDir.existsSync()) {
        tmpDir.deleteSync(recursive: true);
      }
    }
  }
}
