// Pure Dart (no Flutter imports): the release tools in tool/ write appcast.xml
// with the same classes the app uses to read it, so the format cannot drift.
import 'package:xml/xml.dart';

import '../../domain/entities/app_version.dart';
import '../../domain/entities/appcast_release.dart';
import 'release_notes_text.dart';

const sparkleNamespace = 'http://www.andymatuschak.org/xml-namespaces/sparkle';

/// One `<enclosure>` as written in appcast.xml.
class AppcastEnclosure {
  final String url;

  /// `sparkle:version`: `1.2.0+5`.
  final String version;
  final String? shortVersion;
  final String? os;
  final int length;
  final String? type;
  final String? ecdsaSignature;
  final String? installerArguments;

  const AppcastEnclosure({
    required this.url,
    required this.version,
    this.shortVersion,
    this.os,
    this.length = 0,
    this.type,
    this.ecdsaSignature,
    this.installerArguments,
  });

  AppVersion? get parsedVersion =>
      AppVersion.tryParse(version, shortVersion: shortVersion);
}

/// One `<item>` as written in appcast.xml (notes kept as HTML).
class AppcastItem {
  final String title;
  final DateTime? pubDate;

  /// `<description>` without xml:lang.
  final String? descriptionHtml;

  /// `<description xml:lang="..">`, language code -> HTML.
  final Map<String, String> localizedDescriptionHtml;
  final String? releaseNotesLink;
  final String? channel;
  final bool critical;
  final String? criticalBelow;
  final bool forced;
  final String? forcedBelow;
  final List<AppcastEnclosure> enclosures;

  const AppcastItem({
    this.title = '',
    this.pubDate,
    this.descriptionHtml,
    this.localizedDescriptionHtml = const {},
    this.releaseNotesLink,
    this.channel,
    this.critical = false,
    this.criticalBelow,
    this.forced = false,
    this.forcedBelow,
    this.enclosures = const [],
  });

  /// Enclosure for [platform]; an enclosure without `sparkle:os` applies to
  /// every platform.
  AppcastEnclosure? enclosureFor(String platform) {
    final p = platform.toLowerCase();
    for (final e in enclosures) {
      if (e.os?.toLowerCase() == p) return e;
    }
    for (final e in enclosures) {
      if (e.os == null || e.os!.isEmpty) return e;
    }
    return null;
  }
}

/// appcast.xml (Sparkle RSS) reader and writer.
class AppcastDocument {
  final String title;
  final List<AppcastItem> items;

  const AppcastDocument({this.title = '', this.items = const []});

  // ---------------------------------------------------------------- parse

  static AppcastDocument parse(String source) {
    final XmlDocument doc;
    try {
      doc = XmlDocument.parse(source);
    } on XmlException catch (e) {
      throw FormatException('appcast is not valid XML: ${e.message}');
    }
    final channel = doc.findAllElements('channel').firstOrNull;
    if (channel == null) {
      throw const FormatException('appcast has no <channel>');
    }
    final title = _childText(channel, 'title') ?? '';
    final items = channel
        .findElements('item')
        .map(_parseItem)
        .toList(growable: false);
    return AppcastDocument(title: title.trim(), items: items);
  }

  static AppcastItem _parseItem(XmlElement item) {
    String? defaultDescription;
    final localized = <String, String>{};
    for (final d in item.childElements.where(
      (e) => e.name.local == 'description' && e.name.prefix == null,
    )) {
      final lang = d.attributes
          .where((a) => a.name.local == 'lang' && a.name.prefix == 'xml')
          .firstOrNull
          ?.value
          .trim()
          .toLowerCase();
      final text = d.innerText.trim();
      if (lang == null || lang.isEmpty) {
        defaultDescription ??= text;
      } else {
        localized[lang] = text;
      }
    }

    final critical = _sparkleChild(item, 'criticalUpdate');
    final forced = _sparkleChild(item, 'forcedUpdate');

    return AppcastItem(
      title: (_childText(item, 'title') ?? '').trim(),
      pubDate: parseRfc822(_childText(item, 'pubDate')),
      descriptionHtml: defaultDescription,
      localizedDescriptionHtml: localized,
      releaseNotesLink: _sparkleChild(
        item,
        'releaseNotesLink',
      )?.innerText.trim(),
      channel: _sparkleChild(item, 'channel')?.innerText.trim(),
      critical: critical != null,
      criticalBelow: _nonEmpty(_sparkleAttr(critical, 'version')),
      forced: forced != null,
      forcedBelow: _nonEmpty(_sparkleAttr(forced, 'version')),
      enclosures: item.childElements
          .where((e) => e.name.local == 'enclosure' && e.name.prefix == null)
          .map(_parseEnclosure)
          .whereType<AppcastEnclosure>()
          .toList(growable: false),
    );
  }

  static AppcastEnclosure? _parseEnclosure(XmlElement e) {
    final url = e.getAttribute('url')?.trim() ?? '';
    final version = _sparkleAttr(e, 'version')?.trim() ?? '';
    if (url.isEmpty || version.isEmpty) return null;
    return AppcastEnclosure(
      url: url,
      version: version,
      shortVersion: _nonEmpty(_sparkleAttr(e, 'shortVersionString')),
      os: _nonEmpty(_sparkleAttr(e, 'os'))?.toLowerCase(),
      length: int.tryParse(e.getAttribute('length')?.trim() ?? '') ?? 0,
      type: _nonEmpty(e.getAttribute('type')),
      ecdsaSignature: _nonEmpty(_sparkleAttr(e, 'ecdsaSignature')),
      installerArguments: _nonEmpty(_sparkleAttr(e, 'installerArguments')),
    );
  }

  static bool _isSparkle(XmlName name, String local) =>
      name.local == local &&
      (name.namespaceUri == sparkleNamespace || name.prefix == 'sparkle');

  static XmlElement? _sparkleChild(XmlElement parent, String local) =>
      parent.childElements.where((e) => _isSparkle(e.name, local)).firstOrNull;

  static String? _sparkleAttr(XmlElement? element, String local) => element
      ?.attributes
      .where((a) => _isSparkle(a.name, local))
      .firstOrNull
      ?.value;

  static String? _childText(XmlElement parent, String local) => parent
      .childElements
      .where((e) => e.name.local == local && e.name.prefix == null)
      .firstOrNull
      ?.innerText;

  static String? _nonEmpty(String? value) {
    final v = value?.trim();
    return (v == null || v.isEmpty) ? null : v;
  }

  // ---------------------------------------------------------------- write

  String toXml() {
    final builder = XmlBuilder();
    builder.processing('xml', 'version="1.0" encoding="utf-8"');
    builder.element(
      'rss',
      nest: () {
        builder.attribute('version', '2.0');
        builder.namespace(sparkleNamespace, 'sparkle');
        builder.element(
          'channel',
          nest: () {
            builder.element('title', nest: title);
            for (final item in items) {
              _writeItem(builder, item);
            }
          },
        );
      },
    );
    return '${builder.buildDocument().toXmlString(pretty: true, indent: '  ', preserveWhitespace: (node) => node is XmlElement && node.children.isNotEmpty && node.children.every((c) => c is XmlText || c is XmlCDATA))}\n';
  }

  static void _writeItem(XmlBuilder b, AppcastItem item) {
    b.element(
      'item',
      nest: () {
        b.element('title', nest: item.title);
        if (item.pubDate != null) {
          b.element('pubDate', nest: formatRfc822(item.pubDate!));
        }
        final def = item.descriptionHtml;
        if (def != null && def.isNotEmpty) {
          b.element('description', nest: () => b.cdata(def));
        }
        final langs = item.localizedDescriptionHtml.keys.toList()..sort();
        for (final lang in langs) {
          b.element(
            'description',
            nest: () {
              b.attribute('xml:lang', lang);
              b.cdata(item.localizedDescriptionHtml[lang]!);
            },
          );
        }
        if (item.channel != null) {
          b.element('sparkle:channel', nest: item.channel);
        }
        if (item.releaseNotesLink != null) {
          b.element('sparkle:releaseNotesLink', nest: item.releaseNotesLink);
        }
        // Forced also writes criticalUpdate so other Sparkle readers treat
        // it as important too.
        if (item.critical || item.forced) {
          b.element(
            'sparkle:criticalUpdate',
            nest: () {
              final below = item.forced
                  ? (item.forcedBelow ?? item.criticalBelow)
                  : item.criticalBelow;
              if (below != null) b.attribute('sparkle:version', below);
            },
          );
        }
        if (item.forced) {
          b.element(
            'sparkle:forcedUpdate',
            nest: () {
              if (item.forcedBelow != null) {
                b.attribute('sparkle:version', item.forcedBelow!);
              }
            },
          );
        }
        for (final e in item.enclosures) {
          b.element(
            'enclosure',
            nest: () {
              b.attribute('url', e.url);
              b.attribute('sparkle:version', e.version);
              if (e.shortVersion != null) {
                b.attribute('sparkle:shortVersionString', e.shortVersion!);
              }
              if (e.os != null) b.attribute('sparkle:os', e.os!);
              if (e.ecdsaSignature != null) {
                b.attribute('sparkle:ecdsaSignature', e.ecdsaSignature!);
              }
              if (e.installerArguments != null) {
                b.attribute(
                  'sparkle:installerArguments',
                  e.installerArguments!,
                );
              }
              b.attribute('length', '${e.length}');
              if (e.type != null) b.attribute('type', e.type!);
            },
          );
        }
      },
    );
  }

  // ------------------------------------------------------------- releases

  /// Every release for [platform], newest first, without duplicate versions.
  /// Items with `sparkle:channel` are skipped; relative URLs are resolved
  /// against [feedUrl]; only http(s) downloads are kept.
  List<AppcastRelease> history({
    required String platform,
    required Uri feedUrl,
  }) {
    final releases = <AppcastRelease>[];
    for (final item in items) {
      if (item.channel != null && item.channel!.isNotEmpty) continue;
      final enclosure = item.enclosureFor(platform);
      if (enclosure == null) continue;
      final version = enclosure.parsedVersion;
      if (version == null) continue;
      final url = _resolveHttp(feedUrl, enclosure.url);
      if (url == null) continue;

      final localized = <String, String>{
        for (final entry in item.localizedDescriptionHtml.entries)
          entry.key: ReleaseNotesText.fromHtml(entry.value),
      };
      releases.add(
        AppcastRelease(
          version: version,
          displayVersion: enclosure.shortVersion ?? version.label,
          downloadUrl: url,
          title: item.title,
          notes: ReleaseNotesText.fromHtml(item.descriptionHtml),
          localizedNotes: localized,
          releaseNotesUrl: item.releaseNotesLink == null
              ? null
              : _resolveHttp(feedUrl, item.releaseNotesLink!),
          publishedAt: item.pubDate,
          sizeInBytes: enclosure.length,
          os: enclosure.os,
          isCritical: item.critical,
          criticalBelow: AppVersion.tryParse(item.criticalBelow),
          isForced: item.forced,
          forcedBelow: AppVersion.tryParse(item.forcedBelow),
          ecdsaSignature: enclosure.ecdsaSignature,
          installerArguments: enclosure.installerArguments,
        ),
      );
    }
    releases.sort((a, b) => b.version.compareTo(a.version));
    final seen = <AppVersion>{};
    return [
      for (final r in releases)
        if (seen.add(r.version)) r,
    ];
  }

  static Uri? _resolveHttp(Uri base, String reference) {
    final ref = Uri.tryParse(reference.trim());
    if (ref == null) return null;
    final resolved = base.resolveUri(ref);
    final scheme = resolved.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') return null;
    return resolved;
  }

  // ----------------------------------------------------------- RFC 822

  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  /// `Fri, 13 Nov 2026 03:45:00 +0000` (always UTC).
  static String formatRfc822(DateTime date) {
    final d = date.toUtc();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${_days[d.weekday - 1]}, ${two(d.day)} ${_months[d.month - 1]} '
        '${d.year} ${two(d.hour)}:${two(d.minute)}:${two(d.second)} +0000';
  }

  /// Parses RFC 822 dates (`+0700`, `GMT`, `UTC`, `Z`) to UTC.
  static DateTime? parseRfc822(String? input) {
    final text = input?.trim() ?? '';
    if (text.isEmpty) return null;
    final match = RegExp(
      r'^(?:[A-Za-z]{3},\s*)?(\d{1,2})\s+([A-Za-z]{3})\s+(\d{2,4})\s+'
      r'(\d{1,2}):(\d{2})(?::(\d{2}))?\s*([+-]\d{4}|[A-Za-z]+)?$',
    ).firstMatch(text);
    if (match == null) return DateTime.tryParse(text)?.toUtc();
    final month = _months.indexWhere(
      (m) => m.toLowerCase() == match.group(2)!.toLowerCase(),
    );
    if (month < 0) return null;
    var year = int.parse(match.group(3)!);
    if (year < 100) year += 2000;
    final utc = DateTime.utc(
      year,
      month + 1,
      int.parse(match.group(1)!),
      int.parse(match.group(4)!),
      int.parse(match.group(5)!),
      int.parse(match.group(6) ?? '0'),
    );
    final zone = match.group(7);
    if (zone == null || !RegExp(r'^[+-]\d{4}$').hasMatch(zone)) return utc;
    final sign = zone.startsWith('-') ? -1 : 1;
    final offset = Duration(
      hours: int.parse(zone.substring(1, 3)),
      minutes: int.parse(zone.substring(3, 5)),
    );
    return utc.subtract(offset * sign);
  }
}
