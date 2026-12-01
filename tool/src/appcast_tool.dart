// Implementation of tool/appcast.dart (pure Dart, no Flutter).
import 'dart:convert';
import 'dart:io';

import 'package:el_csadmin/features/updater/data/appcast/appcast_format.dart';
import 'package:el_csadmin/features/updater/domain/entities/app_version.dart';

import 'markdown_html.dart';
import 'release_plan.dart';
import 'tool_io.dart';

const appcastTitle = 'CS Admin';
const windowsPublicKeyAsset = 'assets/update/windows_update_pub.pem';

class AppcastTool {
  final Directory repo;

  AppcastTool(this.repo);

  String get defaultKeyDir => joinPath(repo.path, '.release_keys');
  String get defaultPrivateKey => joinPath(defaultKeyDir, 'ecdsa_priv.pem');
  String get publicKeyAsset => joinPath(repo.path, windowsPublicKeyAsset);
  String get defaultDist => joinPath(repo.path, 'dist');

  // ---------------------------------------------------------------- keys

  void keys(ToolArgs a) {
    final platform = a['platform'] ?? 'windows';
    if (platform != 'windows') {
      throw ToolException('--platform must be windows');
    }
    _windowsKeys(a);
  }

  void _windowsKeys(ToolArgs a) {
    final openssl = findOpenssl(a['openssl']);
    final dir = a['dir'] ?? defaultKeyDir;
    final priv = joinPath(dir, 'ecdsa_priv.pem');
    final pub = joinPath(dir, 'ecdsa_pub.pem');
    if (File(priv).existsSync() && !a.flag('force')) {
      throw ToolException(
        'A private key already exists at $priv. Keep using it (apps in the '
        'field trust its public key). Use --force only to start over.',
      );
    }
    Directory(dir).createSync(recursive: true);
    runChecked(openssl, [
      'genpkey',
      '-algorithm',
      'EC',
      '-pkeyopt',
      'ec_paramgen_curve:P-256',
      '-out',
      priv,
    ], what: 'openssl genpkey');
    runChecked(openssl, [
      'pkey',
      '-in',
      priv,
      '-pubout',
      '-out',
      pub,
    ], what: 'openssl pkey');
    File(publicKeyAsset).parent.createSync(recursive: true);
    File(pub).copySync(publicKeyAsset);
    stdout.writeln('Private key : $priv  (back it up; never commit or share)');
    stdout.writeln('Public key  : $pub');
    stdout.writeln('App asset   : $publicKeyAsset  (commit this file)');
  }

  /// Makes sure the Windows signing keys exist, without a manual step:
  /// - private + public key present: nothing to do;
  /// - no private key and no public key yet (first release ever): creates
  ///   both and returns true;
  /// - private key present, public key asset missing: rebuilds the public
  ///   key from the private key;
  /// - public key present but private key missing: throws, because a new
  ///   key would not match the apps already installed (restore the backup).
  bool ensureWindowsKeys({String? key, String? openssl}) {
    final priv = key ?? defaultPrivateKey;
    final hasPriv = File(priv).existsSync();
    final hasPub = File(publicKeyAsset).existsSync();
    if (hasPriv && hasPub) return false;
    if (!hasPriv && hasPub) {
      throw ToolException(
        'Private signing key not found: $priv\n'
        'The app already ships a public key ($windowsPublicKeyAsset), so a '
        'NEW key would not match the installed apps.\n'
        'Copy ecdsa_priv.pem from the backup to ${File(priv).parent.path}.',
      );
    }
    if (hasPriv && !hasPub) {
      final exe = findOpenssl(openssl);
      File(publicKeyAsset).parent.createSync(recursive: true);
      runChecked(exe, [
        'pkey',
        '-in',
        priv,
        '-pubout',
        '-out',
        publicKeyAsset,
      ], what: 'openssl pkey');
      stdout.writeln(
        'Public key rebuilt from the private key: $publicKeyAsset',
      );
      return false;
    }
    _windowsKeys(
      ToolArgs.parse([
        '--dir',
        File(priv).parent.path,
        if (openssl != null) ...['--openssl', openssl],
      ]),
    );
    if (File(priv).absolute.path.toLowerCase() !=
        File(
          joinPath(File(priv).parent.path, 'ecdsa_priv.pem'),
        ).absolute.path.toLowerCase()) {
      File(joinPath(File(priv).parent.path, 'ecdsa_priv.pem')).renameSync(priv);
    }
    return true;
  }

  // ----------------------------------------------------------------- add

  /// Signs, verifies, copies the package to `dist/<version>/` and writes the
  /// appcast item. Returns the path of the appcast file.
  String add(ToolArgs a) {
    final platform = a['platform'] ?? '';
    if (platform != 'windows') {
      throw ToolException('--platform must be windows');
    }
    final fileArg = a['file'];
    if (fileArg == null) throw ToolException('--file is required');
    final file = File(fileArg);
    if (!file.existsSync()) throw ToolException('File not found: $fileArg');
    // Without --base-url the package URL is relative to appcast.xml
    // (`1.2.3_4/CSAdmin-1.2.3-win64.zip`), so dist\ can be copied as it is
    // (WinSCP, scp or upload_release.bat).
    final baseUrl = a['base-url']?.trim() ?? '';
    Uri? base;
    if (baseUrl.isNotEmpty) {
      base = Uri.tryParse(baseUrl.replaceAll(RegExp(r'/+$'), ''));
      if (base == null || !(base.isScheme('http') || base.isScheme('https'))) {
        throw ToolException('--base-url must be an http(s) URL');
      }
    }

    final version = _version(a);
    final dist = a['dist'] ?? defaultDist;
    final appcastPath = a['appcast'] ?? joinPath(dist, 'appcast.xml');
    final keep = int.tryParse(a['keep'] ?? '10') ?? 10;
    final notes = _notes(a['notes']);

    final critical = a.flag('critical') || a['critical-below'] != null;
    final forced = a.flag('force') || a['force-below'] != null;
    for (final b in [a['critical-below'], a['force-below']]) {
      if (b != null && AppVersion.tryParse(b) == null) {
        throw ToolException('Invalid version: $b');
      }
    }

    final folder = ReleasePlan.versionFolder(version);
    final name = file.uri.pathSegments.last;
    final target = File(joinPath(dist, folder, name));
    target.parent.createSync(recursive: true);
    if (File(file.absolute.path).absolute.path.toLowerCase() !=
        target.absolute.path.toLowerCase()) {
      file.copySync(target.path);
    }
    final url = base == null
        ? Uri(pathSegments: [folder, name])
        : base.replace(
            pathSegments: [
              ...base.pathSegments.where((s) => s.isNotEmpty),
              folder,
              name,
            ],
          );
    final length = target.lengthSync();

    final signature = signWindows(
      target,
      key: a['key'] ?? defaultPrivateKey,
      publicKey: a['public-key'] ?? publicKeyAsset,
      openssl: a['openssl'],
    );
    final lower = name.toLowerCase();
    final enclosure = AppcastEnclosure(
      url: url.toString(),
      version: version.full,
      shortVersion: version.shortLabel,
      os: 'windows',
      length: length,
      type: lower.endsWith('.zip')
          ? 'application/zip'
          : 'application/octet-stream',
      ecdsaSignature: signature,
      installerArguments: a['installer-args'],
    );

    final item = AppcastItem(
      title: 'Version ${version.shortLabel}',
      pubDate: DateTime.now().toUtc(),
      descriptionHtml: notes.defaultHtml,
      localizedDescriptionHtml: notes.localized,
      releaseNotesLink: a['release-notes-url'],
      critical: critical,
      criticalBelow: a['critical-below'],
      forced: forced,
      forcedBelow: a['force-below'],
      enclosures: [enclosure],
    );

    final existing = File(appcastPath).existsSync()
        ? AppcastDocument.parse(File(appcastPath).readAsStringSync())
        : const AppcastDocument(title: appcastTitle);
    final doc = mergeItem(existing, item, platform: platform, keep: keep);
    writeText(appcastPath, doc.toXml());

    stdout.writeln('Package : ${target.path} ($length bytes)');
    stdout.writeln('URL     : $url');
    stdout.writeln('Appcast : $appcastPath');
    return appcastPath;
  }

  AppVersion _version(ToolArgs a) {
    final text =
        a['version'] ??
        ReleasePlan.pubspecVersion(
          File(joinPath(repo.path, 'pubspec.yaml')).readAsStringSync(),
        )?.full;
    final v = AppVersion.tryParse(text);
    if (v == null) throw ToolException('Invalid --version: $text');
    return v;
  }

  /// Replaces the item with the same version for [platform], keeps the
  /// newest first and at most [keep] items per platform.
  static AppcastDocument mergeItem(
    AppcastDocument doc,
    AppcastItem item, {
    required String platform,
    int keep = 10,
  }) {
    final newVersion = item.enclosures.first.parsedVersion;
    final items = [
      for (final i in doc.items)
        if (!(i.enclosures.any((e) => e.os == platform) &&
            i.enclosureFor(platform)?.parsedVersion == newVersion))
          i,
      item,
    ];
    AppVersion versionOf(AppcastItem i) => i.enclosures
        .map((e) => e.parsedVersion)
        .nonNulls
        .fold<AppVersion>(
          AppVersion([0, 0, 0]),
          (best, v) => v > best ? v : best,
        );
    items.sort((x, y) => versionOf(y).compareTo(versionOf(x)));

    final counts = <String, int>{};
    final kept = <AppcastItem>[];
    for (final i in items) {
      final os = i.enclosures.isEmpty ? '' : (i.enclosures.first.os ?? '');
      final n = (counts[os] ?? 0) + 1;
      counts[os] = n;
      if (n <= keep) kept.add(i);
    }
    return AppcastDocument(
      title: doc.title.isEmpty ? appcastTitle : doc.title,
      items: kept,
    );
  }

  /// openssl DER signature (base64), verified right away with the public
  /// key the app ships. Throws when it does not verify.
  String signWindows(
    File file, {
    required String key,
    required String publicKey,
    String? openssl,
  }) {
    if (!File(key).existsSync()) {
      throw ToolException(
        'Private key not found: $key. Run `dart run tool/appcast.dart keys '
        '--platform windows` once, or pass --key.',
      );
    }
    if (!File(publicKey).existsSync()) {
      throw ToolException('Public key asset not found: $publicKey');
    }
    final exe = findOpenssl(openssl);
    final tmp = Directory.systemTemp.createTempSync('${appSlug}_sign');
    try {
      final sig = joinPath(tmp.path, 'package.sig');
      runChecked(exe, [
        'dgst',
        '-sha256',
        '-sign',
        key,
        '-out',
        sig,
        file.path,
      ], what: 'openssl dgst -sign');
      final verify = Process.runSync(exe, [
        'dgst',
        '-sha256',
        '-verify',
        publicKey,
        '-signature',
        sig,
        file.path,
      ]);
      if (verify.exitCode != 0 || !'${verify.stdout}'.contains('Verified OK')) {
        throw ToolException(
          'Signature does not verify with $publicKey. The private key does '
          'not match the public key in the app; stopping.',
        );
      }
      return base64Encode(File(sig).readAsBytesSync());
    } finally {
      tmp.deleteSync(recursive: true);
    }
  }

  // --------------------------------------------------------------- notes

  /// `--notes` file (default notes) or folder (en.md, id.md, ...; the
  /// default description is English or the first one).
  static ({String? defaultHtml, Map<String, String> localized}) _notes(
    String? path,
  ) {
    if (path == null) return (defaultHtml: null, localized: const {});
    if (File(path).existsSync()) {
      final html = markdownToHtml(File(path).readAsStringSync());
      return (defaultHtml: html, localized: const {});
    }
    final dir = Directory(path);
    if (!dir.existsSync()) throw ToolException('Notes not found: $path');
    final localized = <String, String>{};
    final files =
        dir
            .listSync()
            .whereType<File>()
            .where((f) => f.path.toLowerCase().endsWith('.md'))
            .toList()
          ..sort((x, y) => x.path.compareTo(y.path));
    for (final f in files) {
      final lang = f.uri.pathSegments.last
          .replaceAll(RegExp(r'\.md$', caseSensitive: false), '')
          .toLowerCase();
      final text = f.readAsStringSync();
      if (text.trim().isEmpty) continue;
      localized[lang] = markdownToHtml(text);
    }
    if (localized.isEmpty) return (defaultHtml: null, localized: localized);
    return (
      defaultHtml: localized['en'] ?? localized.values.first,
      localized: localized,
    );
  }

  // ---------------------------------------------------------------- list

  Future<void> list(ToolArgs a) async {
    final String xml;
    final Uri feed;
    final url = a['url'];
    if (url != null) {
      feed = Uri.parse(url);
      final client = HttpClient();
      try {
        final request = await client.getUrl(feed);
        request.headers.set('Cache-Control', 'no-cache');
        final response = await request.close();
        if (response.statusCode != 200) {
          throw ToolException('GET $url -> HTTP ${response.statusCode}');
        }
        xml = await response.transform(utf8.decoder).join();
      } finally {
        client.close();
      }
    } else {
      final path = a['appcast'] ?? joinPath(defaultDist, 'appcast.xml');
      if (!File(path).existsSync()) throw ToolException('Not found: $path');
      xml = File(path).readAsStringSync();
      feed = Uri.parse(a['feed-url'] ?? 'http://localhost/appcast.xml');
    }
    final doc = AppcastDocument.parse(xml);
    for (final platform in ['windows']) {
      final releases = doc.history(platform: platform, feedUrl: feed);
      stdout.writeln('[$platform] ${releases.length} release(s)');
      for (final r in releases) {
        final flags = [
          if (r.isForced)
            'forced${r.forcedBelow == null ? '' : ' <${r.forcedBelow}'}',
          if (r.isCritical && !r.isForced)
            'critical${r.criticalBelow == null ? '' : ' <${r.criticalBelow}'}',
          if (platform == 'windows' && r.ecdsaSignature == null) 'UNSIGNED',
        ];
        stdout.writeln(
          '  ${r.version.full.padRight(12)} '
          '${r.publishedAt?.toIso8601String().substring(0, 10) ?? '-'.padRight(10)} '
          '${'${r.sizeInBytes}'.padLeft(10)} B  '
          '${flags.isEmpty ? '' : '[${flags.join(', ')}] '}${r.downloadUrl}',
        );
        final langs = r.localizedNotes.keys.join(', ');
        if (langs.isNotEmpty) stdout.writeln('      notes: $langs');
      }
    }
  }
}
