import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:el_csadmin/core/config/app_update_config.dart';
import 'package:el_csadmin/features/updater/data/appcast/appcast_format.dart';
import 'package:el_csadmin/features/updater/data/appcast/release_notes_text.dart';
import 'package:el_csadmin/features/updater/data/windows/ecdsa_p256.dart';
import 'package:el_csadmin/features/updater/domain/appcast_url_rules.dart';
import 'package:el_csadmin/features/updater/domain/entities/app_version.dart';

const _feed = 'http://192.168.0.235:8090/cs-admin/appcast.xml';

const _appcast = '''<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>Monitoring App</title>
    <item>
      <title>Version 1.3.0</title>
      <pubDate>Fri, 13 Nov 2026 10:45:00 +0700</pubDate>
      <description><![CDATA[<h2>What's new</h2><ul><li>Fast &amp; safe</li><li>Bug fixes</li></ul>]]></description>
      <description xml:lang="en"><![CDATA[<ul><li>Fast &amp; safe</li></ul>]]></description>
      <description xml:lang="id"><![CDATA[<ul><li>Cepat</li></ul>]]></description>
      <sparkle:criticalUpdate sparkle:version="1.1.0"/>
      <sparkle:forcedUpdate sparkle:version="1.1.0"/>
      <enclosure url="1.3.0+7/CSAdmin-1.3.0-win64.zip" sparkle:version="1.3.0+7"
          sparkle:shortVersionString="1.3.0" sparkle:os="windows"
          sparkle:ecdsaSignature="MEUCIQ" length="2048" type="application/zip"/>
    </item>
    <item>
      <title>Beta</title>
      <sparkle:channel>beta</sparkle:channel>
      <enclosure url="http://x/beta.zip" sparkle:version="9.0.0+1" sparkle:os="windows"/>
    </item>
    <item>
      <title>Mac 1.3.0</title>
      <enclosure url="http://x/mac.zip" sparkle:version="7" sparkle:shortVersionString="1.3.0"
          sparkle:os="macos" sparkle:edSignature="ed" length="10"/>
    </item>
    <item>
      <title>Both platforms</title>
      <description>Plain text, no tags.</description>
      <enclosure url="http://x/1.2.0.zip" sparkle:version="1.2.0+5" length="5"/>
    </item>
    <item>
      <title>Duplicate</title>
      <enclosure url="http://x/dup.zip" sparkle:version="1.2.0+5" sparkle:os="windows"/>
    </item>
    <item>
      <title>Bad URL</title>
      <enclosure url="ftp://x/a.zip" sparkle:version="1.0.0+1" sparkle:os="windows"/>
    </item>
  </channel>
</rss>''';

void main() {
  group('AppVersion', () {
    test('parses semver, build and build-only with short version', () {
      expect(AppVersion.parse('1.2.3+45').label, '1.2.3 (45)');
      expect(AppVersion.parse('1.2.3').shortLabel, '1.2.3');
      expect(AppVersion.parse('1.2').full, '1.2.0');
      expect(AppVersion.parse('45', shortVersion: '1.2.3').full, '1.2.3+45');
      expect(AppVersion.parse('v1.2.3-beta+4').full, '1.2.3+4');
      expect(AppVersion.tryParse('abc'), isNull);
      expect(AppVersion.tryParse('1.2.3+x'), isNull);
    });

    test('compares semver first, then build', () {
      expect(AppVersion.parse('1.2.10') > AppVersion.parse('1.2.9'), isTrue);
      expect(
        AppVersion.parse('1.3.0+1') > AppVersion.parse('1.2.9+99'),
        isTrue,
      );
      expect(AppVersion.parse('1.2.3+5') > AppVersion.parse('1.2.3+4'), isTrue);
      expect(AppVersion.parse('1.2.0'), AppVersion.parse('1.2'));
      expect(AppVersion.parse('1.2.3+4').nextPatch().full, '1.2.4+5');
    });
  });

  group('AppcastUrlRules', () {
    test('http and https on any host (internal servers)', () {
      expect(AppcastUrlRules.isAllowed('https://example.com/a.xml'), isTrue);
      expect(AppcastUrlRules.isAllowed(_feed), isTrue);
      expect(AppcastUrlRules.isAllowed('http://115.85.84.52:9001/a'), isTrue);
      expect(AppcastUrlRules.isAllowed('ftp://10.0.0.1/a.xml'), isFalse);
      expect(AppcastUrlRules.isAllowed('/appcast.xml'), isFalse);
      expect(AppcastUrlRules.isAllowed(''), isFalse);
    });

    test('folder of APPCAST_URL (where the release files go)', () {
      expect(
        AppcastUrlRules.folderOf(
          'http://192.168.0.235:8090/cs-admin/appcast.xml',
        ),
        'http://192.168.0.235:8090/cs-admin',
      );
      expect(
        AppcastUrlRules.folderOf('https://h.example.com/a/b/appcast.xml?x=1'),
        'https://h.example.com/a/b',
      );
      expect(
        AppcastUrlRules.folderOf('http://127.0.0.1:5500/appcast.xml'),
        'http://127.0.0.1:5500',
      );
      expect(AppcastUrlRules.folderOf(''), isNull);
      expect(AppcastUrlRules.folderOf('ftp://h/appcast.xml'), isNull);
    });

    test('AppUpdateConfig: APPCAST_URL turns it on, like OLT', () {
      const empty = AppUpdateConfig();
      expect(empty.isEnabled, isFalse, reason: 'empty APPCAST_URL = off');
      expect(empty.initialDelay, const Duration(seconds: 120));
      expect(empty.checkInterval, const Duration(minutes: 60));
      expect(
        const AppUpdateConfig(appcastUrl: 'ftp://h/a.xml').isEnabled,
        isFalse,
      );
      expect(const AppUpdateConfig(appcastUrl: 'not a url').isEnabled, isFalse);
      expect(
        const AppUpdateConfig(
          appcastUrl: ' http://10.0.0.1:8090/cs-admin/appcast.xml ',
        ).feedUri.toString(),
        'http://10.0.0.1:8090/cs-admin/appcast.xml',
      );
      expect(
        const AppUpdateConfig(checkIntervalMinutes: 5).checkIntervalMinutes,
        60,
      );
      expect(
        const AppUpdateConfig(checkIntervalMinutes: 99999).checkIntervalMinutes,
        10080,
      );
      expect(
        const AppUpdateConfig(
          appcastUrl: 'https://h/cs-admin/appcast.xml',
        ).isEnabled,
        isTrue,
      );
    });
  });

  group('appcast parser', () {
    final doc = AppcastDocument.parse(_appcast);

    test('windows history: newest first, no duplicates, channel skipped', () {
      final history = doc.history(
        platform: 'windows',
        feedUrl: Uri.parse(_feed),
      );
      expect(history.map((r) => r.version.full), ['1.3.0+7', '1.2.0+5']);
      final latest = history.first;
      expect(
        latest.downloadUrl.toString(),
        'http://192.168.0.235:8090/cs-admin/1.3.0+7/CSAdmin-1.3.0-win64.zip',
      );
      expect(latest.sizeInBytes, 2048);
      expect(latest.ecdsaSignature, 'MEUCIQ');
      expect(latest.isForced, isTrue);
      expect(latest.forcedBelow!.full, '1.1.0');
      expect(latest.isCritical, isTrue);
      expect(latest.publishedAt, DateTime.utc(2026, 11, 13, 3, 45));
    });

    test('localized notes with fallback', () {
      final latest = doc
          .history(platform: 'windows', feedUrl: Uri.parse(_feed))
          .first;
      expect(latest.notesFor('id'), '• Cepat');
      expect(latest.notesFor('en'), '• Fast & safe');
      expect(latest.notesFor('fr'), "What's new\n\n• Fast & safe\n• Bug fixes");
    });

    test('enclosure without os counts for both platforms', () {
      final mac = doc.history(platform: 'macos', feedUrl: Uri.parse(_feed));
      expect(mac.map((r) => r.version.full), ['1.3.0+7', '1.2.0+5']);
      expect(mac.last.notes, 'Plain text, no tags.');
    });

    test('forced bounds and criticality', () {
      final r = doc
          .history(platform: 'windows', feedUrl: Uri.parse(_feed))
          .first;
      expect(r.isForcedFor(AppVersion.parse('1.0.9')), isTrue);
      expect(r.isForcedFor(AppVersion.parse('1.1.0')), isFalse);
      expect(r.isCriticalFor(AppVersion.parse('1.0.0')), isTrue);
    });

    test('invalid XML throws FormatException', () {
      expect(() => AppcastDocument.parse('<rss'), throwsFormatException);
      expect(() => AppcastDocument.parse('<rss/>'), throwsFormatException);
    });
  });

  group('appcast writer', () {
    test('round trip keeps every field', () {
      final original = AppcastDocument(
        title: 'Monitoring App',
        items: [
          AppcastItem(
            title: 'Version 2.0.0',
            pubDate: DateTime.utc(2026, 11, 13, 4, 5, 6),
            descriptionHtml: '<p>Default</p>',
            localizedDescriptionHtml: const {
              'en': '<p>Default</p>',
              'id': '<p>Bawaan</p>',
            },
            releaseNotesLink: 'https://x/notes',
            forced: true,
            forcedBelow: '1.5.0',
            enclosures: const [
              AppcastEnclosure(
                url: 'http://192.168.0.235:8090/cs-admin/2.0.0+9/a.zip',
                version: '2.0.0+9',
                shortVersion: '2.0.0',
                os: 'windows',
                length: 42,
                type: 'application/zip',
                ecdsaSignature: 'c2ln',
                installerArguments: '/S',
              ),
            ],
          ),
        ],
      );
      final xml = original.toXml();
      expect(
        xml,
        contains('<sparkle:criticalUpdate sparkle:version="1.5.0"/>'),
      );
      expect(xml, contains('<description xml:lang="id">'));
      final parsed = AppcastDocument.parse(xml);
      final item = parsed.items.single;
      expect(item.title, 'Version 2.0.0');
      expect(item.pubDate, DateTime.utc(2026, 11, 13, 4, 5, 6));
      expect(item.descriptionHtml, '<p>Default</p>');
      expect(item.localizedDescriptionHtml['id'], '<p>Bawaan</p>');
      expect(item.forced, isTrue);
      expect(item.critical, isTrue);
      expect(item.forcedBelow, '1.5.0');
      expect(item.releaseNotesLink, 'https://x/notes');
      final e = item.enclosures.single;
      expect(
        [
          e.url,
          e.version,
          e.shortVersion,
          e.os,
          e.length,
          e.type,
          e.ecdsaSignature,
          e.installerArguments,
        ],
        [
          'http://192.168.0.235:8090/cs-admin/2.0.0+9/a.zip',
          '2.0.0+9',
          '2.0.0',
          'windows',
          42,
          'application/zip',
          'c2ln',
          '/S',
        ],
      );
      final r = parsed
          .history(platform: 'windows', feedUrl: Uri.parse(_feed))
          .single;
      expect(r.isForcedFor(AppVersion.parse('1.4.0')), isTrue);
      expect(r.notesFor('id'), 'Bawaan');
    });

    test('RFC 822 dates', () {
      expect(
        AppcastDocument.formatRfc822(DateTime.utc(2026, 11, 13, 3, 4, 5)),
        'Fri, 13 Nov 2026 03:04:05 +0000',
      );
      expect(
        AppcastDocument.parseRfc822('Wed, 25 Mar 2026 12:00:00 GMT'),
        DateTime.utc(2026, 3, 25, 12),
      );
      expect(
        AppcastDocument.parseRfc822('25 Mar 2026 12:00:00 -0130'),
        DateTime.utc(2026, 3, 25, 13, 30),
      );
    });
  });

  test('release notes HTML to text', () {
    expect(
      ReleaseNotesText.fromHtml('<p>A&nbsp;&lt;b&gt;</p><p>B</p>'),
      'A <b>\n\nB',
    );
    expect(ReleaseNotesText.fromHtml('  keep   spacing  '), 'keep   spacing');
    expect(
      ReleaseNotesText.fromHtml('<ul><li>One</li><li>Two</li></ul>'),
      '• One\n• Two',
    );
  });

  group('ECDSA helpers', () {
    test('DER signature to raw r||s', () {
      // r has a leading 0x00 (high bit set), s is short.
      final der = [
        0x30,
        0x27,
        0x02,
        0x21,
        0x00,
        ...List.filled(32, 0x81),
        0x02,
        0x02,
        0x01,
        0x02,
      ];
      final raw = EcdsaSignatureCodec.derToRaw(der);
      expect(raw.length, 64);
      expect(raw.sublist(0, 32), List.filled(32, 0x81));
      expect(raw.sublist(32, 62), List.filled(30, 0));
      expect(raw.sublist(62), [0x01, 0x02]);
      expect(
        () => EcdsaSignatureCodec.derToRaw([0x31, 0x00]),
        throwsFormatException,
      );
    });

    test('SPKI PEM parse', () {
      final der = [
        ...EcdsaP256PublicKey.spkiPrefix,
        ...List.filled(32, 1),
        ...List.filled(32, 2),
      ];
      final pem =
          '-----BEGIN PUBLIC KEY-----\n'
          '${base64Encode(der)}\n-----END PUBLIC KEY-----\n';
      final key = EcdsaP256PublicKey.fromPem(pem);
      expect(key.x, List.filled(32, 1));
      expect(key.y, List.filled(32, 2));
      expect(
        () => EcdsaP256PublicKey.fromPem(
          '-----BEGIN PUBLIC KEY-----\n'
          'AAAA\n-----END PUBLIC KEY-----',
        ),
        throwsFormatException,
      );
    });
  });
}
