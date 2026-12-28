// ignore_for_file: depend_on_referenced_packages

import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:xml/xml.dart';

/// Reads `useAppUpdate` from a brand config source. Mirrors `BrandConfig`,
/// where update checks default to `false` unless explicitly enabled.
bool parseUseAppUpdate(String brandConfigSource) {
  final RegExpMatch? match = RegExp(
    r'useAppUpdate\s*=>\s*(true|false)',
  ).firstMatch(brandConfigSource);
  return match?.group(1) == 'true';
}

/// Artifacts produced by `release --complete` on Windows. Appcast is published
/// for update-enabled brands; brands with updates disabled ship a portable ZIP
/// next to the Setup installer instead.
({bool makeInstaller, bool makeZip, bool makeAppcast}) completePipelineSteps({
  required bool useAppUpdate,
}) {
  return (
    makeInstaller: true,
    makeZip: !useAppUpdate,
    makeAppcast: useAppUpdate,
  );
}

/// SemVer + monotonic build number (`major.minor.patch+build`).
class AppVersionSpec implements Comparable<AppVersionSpec> {
  final int major;
  final int minor;
  final int patch;
  final int build;

  const AppVersionSpec({
    required this.major,
    required this.minor,
    required this.patch,
    required this.build,
  });

  static final RegExp _pattern = RegExp(
    r'^(\d+)\.(\d+)\.(\d+)(?:\+(\d+))?$',
  );

  static AppVersionSpec? tryParse(String raw) {
    final RegExpMatch? match = _pattern.firstMatch(raw.trim());
    if (match == null) return null;
    return AppVersionSpec(
      major: int.parse(match.group(1)!),
      minor: int.parse(match.group(2)!),
      patch: int.parse(match.group(3)!),
      build: match.group(4) != null ? int.parse(match.group(4)!) : 1,
    );
  }

  static AppVersionSpec parse(String raw) {
    final AppVersionSpec? parsed = tryParse(raw);
    if (parsed == null) {
      throw FormatException(
        "Invalid version '$raw'. Expected SemVer format 'x.y.z+n' (e.g. '2.0.13+14').",
      );
    }
    return parsed;
  }

  String get shortVersion => '$major.$minor.$patch';
  String get fullVersion => '$major.$minor.$patch+$build';
  String get folderName => '$major.$minor.${patch}_$build';

  /// Applies a version bump (`none`, `revision`, `patch`, `minor`, `major`).
  AppVersionSpec bump(String bumpType) {
    return switch (bumpType.trim().toLowerCase()) {
      'none' || 'keep' || 'same' => this,
      'revision' || 'rev' => AppVersionSpec(
        major: major,
        minor: minor,
        patch: patch,
        build: build + 1,
      ),
      'patch' => AppVersionSpec(
        major: major,
        minor: minor,
        patch: patch + 1,
        build: build + 1,
      ),
      'minor' => AppVersionSpec(
        major: major,
        minor: minor + 1,
        patch: 0,
        build: build + 1,
      ),
      'major' => AppVersionSpec(
        major: major + 1,
        minor: 0,
        patch: 0,
        build: build + 1,
      ),
      _ => throw ArgumentError("Unsupported bump type '$bumpType'."),
    };
  }

  @override
  int compareTo(AppVersionSpec other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    if (patch != other.patch) return patch.compareTo(other.patch);
    return build.compareTo(other.build);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppVersionSpec &&
          major == other.major &&
          minor == other.minor &&
          patch == other.patch &&
          build == other.build;

  @override
  int get hashCode => Object.hash(major, minor, patch, build);

  @override
  String toString() => fullVersion;
}

/// Platform artifact metadata stored under `platforms.windows` in `releases.json`.
class ReleaseArtifact {
  final String file;
  final int length;
  final String sha256;
  final String? ecdsaSignature;

  const ReleaseArtifact({
    required this.file,
    required this.length,
    required this.sha256,
    this.ecdsaSignature,
  });

  factory ReleaseArtifact.fromJson(Map<String, dynamic> json) {
    return ReleaseArtifact(
      file: (json['file'] as String? ?? '').trim(),
      length: (json['length'] as num?)?.toInt() ?? 0,
      sha256: (json['sha256'] as String? ?? '').trim().toLowerCase(),
      ecdsaSignature: _nonEmptyOrNull(json['ecdsaSignature'] as String?),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'file': file,
      'length': length,
      'sha256': sha256,
      if (ecdsaSignature != null && ecdsaSignature!.isNotEmpty)
        'ecdsaSignature': ecdsaSignature,
    };
  }
}

/// Single release entry stored in `app_config/brands/<brand>/releases.json`.
class ReleaseEntry {
  final String version;
  final String date;
  final String urgency;
  final String? below;
  final List<String> notes;
  final Map<String, ReleaseArtifact> platforms;

  const ReleaseEntry({
    required this.version,
    required this.date,
    required this.urgency,
    this.below,
    this.notes = const [],
    this.platforms = const {},
  });

  factory ReleaseEntry.fromJson(Map<String, dynamic> json) {
    final Map<String, ReleaseArtifact> parsedPlatforms = {};
    final dynamic rawPlatforms = json['platforms'];
    if (rawPlatforms is Map) {
      for (final MapEntry<dynamic, dynamic> entry in rawPlatforms.entries) {
        if (entry.key is String && entry.value is Map) {
          parsedPlatforms[(entry.key as String).toLowerCase()] =
              ReleaseArtifact.fromJson(
                Map<String, dynamic>.from(entry.value as Map),
              );
        }
      }
    }

    final List<String> parsedNotes = [];
    final dynamic rawNotes = json['notes'];
    if (rawNotes is List) {
      for (final dynamic item in rawNotes) {
        final String line = item.toString().trim();
        if (line.isNotEmpty) {
          parsedNotes.add(line);
        }
      }
    }

    return ReleaseEntry(
      version: (json['version'] as String? ?? '').trim(),
      date: (json['date'] as String? ?? '').trim(),
      urgency: ReleaseManager.normalizeUrgency(
        json['urgency'] as String? ?? 'normal',
      ),
      below: _nonEmptyOrNull(json['below'] as String?),
      notes: parsedNotes,
      platforms: parsedPlatforms,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'version': version,
      'date': date,
      'urgency': urgency,
      if (below != null && below!.isNotEmpty) 'below': below,
      'notes': notes,
      'platforms': <String, dynamic>{
        for (final MapEntry<String, ReleaseArtifact> e in platforms.entries)
          e.key: e.value.toJson(),
      },
    };
  }

  ReleaseEntry copyWith({
    String? version,
    String? date,
    String? urgency,
    String? below,
    bool clearBelow = false,
    List<String>? notes,
    Map<String, ReleaseArtifact>? platforms,
  }) {
    return ReleaseEntry(
      version: version ?? this.version,
      date: date ?? this.date,
      urgency: urgency ?? this.urgency,
      below: clearBelow ? null : (below ?? this.below),
      notes: notes ?? this.notes,
      platforms: platforms ?? this.platforms,
    );
  }
}

/// Complete brand release history loaded from
/// `app_config/brands/<brand>/releases.json`.
class BrandReleaseHistory {
  final String brandId;
  final int maxAppcastItems;
  final List<ReleaseEntry> releases;

  const BrandReleaseHistory({
    required this.brandId,
    this.maxAppcastItems = 10,
    this.releases = const [],
  });

  factory BrandReleaseHistory.fromJson(
    Map<String, dynamic> json, {
    required String fallbackBrandId,
  }) {
    final List<ReleaseEntry> parsedReleases = [];
    final dynamic rawList = json['releases'];
    if (rawList is List) {
      for (final dynamic entry in rawList) {
        if (entry is Map) {
          parsedReleases.add(
            ReleaseEntry.fromJson(Map<String, dynamic>.from(entry)),
          );
        }
      }
    }

    final int maxItems =
        (json['maxAppcastItems'] as num?)?.toInt() ??
        (json['maxAppcastItemsPerOs'] as num?)?.toInt() ??
        10;

    return BrandReleaseHistory(
      brandId: _nonEmptyOrNull(json['brandId'] as String?) ?? fallbackBrandId,
      maxAppcastItems: maxItems,
      releases: parsedReleases,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'brandId': brandId,
      'maxAppcastItems': maxAppcastItems,
      'releases': releases.map((r) => r.toJson()).toList(),
    };
  }

  /// Highest valid SemVer version in [releases], falling back to `1.0.0+1`.
  AppVersionSpec get latestVersionSpec {
    AppVersionSpec? best;
    for (final ReleaseEntry entry in releases) {
      final AppVersionSpec? parsed = AppVersionSpec.tryParse(entry.version);
      if (parsed != null && (best == null || parsed.compareTo(best) > 0)) {
        best = parsed;
      }
    }
    return best ?? const AppVersionSpec(major: 1, minor: 0, patch: 0, build: 1);
  }

  String get latestVersion => latestVersionSpec.fullVersion;

  ReleaseEntry? findByVersion(String version) {
    final AppVersionSpec? target = AppVersionSpec.tryParse(version);
    for (final ReleaseEntry entry in releases) {
      if (entry.version == version) return entry;
      if (target != null && AppVersionSpec.tryParse(entry.version) == target) {
        return entry;
      }
    }
    return null;
  }

  /// Inserts or updates a Windows release entry, sorting descending by version.
  BrandReleaseHistory upsertWindowsRelease({
    required String version,
    required ReleaseArtifact artifact,
    required String urgency,
    required List<String> notes,
    String? below,
    DateTime? timestampUtc,
  }) {
    final AppVersionSpec parsedVersion = AppVersionSpec.parse(version);
    final String normalizedUrgency = ReleaseManager.normalizeUrgency(urgency);
    final String isoDate = (timestampUtc ?? DateTime.now().toUtc())
        .toIso8601String();

    final List<ReleaseEntry> updated = List<ReleaseEntry>.from(releases);
    final int existingIndex = updated.indexWhere((e) {
      final AppVersionSpec? spec = AppVersionSpec.tryParse(e.version);
      return spec == parsedVersion || e.version == parsedVersion.fullVersion;
    });

    if (existingIndex >= 0) {
      final ReleaseEntry existing = updated[existingIndex];
      final Map<String, ReleaseArtifact> mergedPlatforms =
          Map<String, ReleaseArtifact>.from(existing.platforms);
      mergedPlatforms['windows'] = artifact;

      updated[existingIndex] = existing.copyWith(
        version: parsedVersion.fullVersion,
        date: isoDate,
        urgency: normalizedUrgency,
        below: below,
        clearBelow: below == null || below.trim().isEmpty,
        notes: notes.isNotEmpty ? notes : existing.notes,
        platforms: mergedPlatforms,
      );
    } else {
      updated.add(
        ReleaseEntry(
          version: parsedVersion.fullVersion,
          date: isoDate,
          urgency: normalizedUrgency,
          below: _nonEmptyOrNull(below),
          notes: notes,
          platforms: {'windows': artifact},
        ),
      );
    }

    updated.sort((a, b) {
      final AppVersionSpec? specA = AppVersionSpec.tryParse(a.version);
      final AppVersionSpec? specB = AppVersionSpec.tryParse(b.version);
      if (specA != null && specB != null) {
        return specB.compareTo(specA);
      }
      return b.version.compareTo(a.version);
    });

    return BrandReleaseHistory(
      brandId: brandId,
      maxAppcastItems: maxAppcastItems,
      releases: updated,
    );
  }
}

/// Manages `app_config/brands/<brand>/releases.json`, auto-generated
/// `CHANGELOG.md`, and Windows Sparkle RSS 2.0 `appcast.xml`.
abstract final class ReleaseManager {
  static const List<String> validBumpTypes = [
    'none',
    'revision',
    'patch',
    'minor',
    'major',
  ];

  static const List<String> validUrgencies = [
    'normal',
    'critical',
    'forced',
  ];

  static String normalizeBumpType(String raw) {
    final String lower = raw.trim().toLowerCase();
    return switch (lower) {
      'none' || 'keep' || 'same' => 'none',
      'revision' || 'rev' => 'revision',
      'patch' => 'patch',
      'minor' => 'minor',
      'major' => 'major',
      _ => lower,
    };
  }

  static bool isBumpToken(String raw) {
    final String lower = raw.trim().toLowerCase();
    return const {
      'none',
      'keep',
      'same',
      'revision',
      'rev',
      'patch',
      'minor',
      'major',
    }.contains(lower);
  }

  static String normalizeUrgency(String raw) {
    final String lower = raw.trim().toLowerCase();
    return switch (lower) {
      'force' || 'forced' => 'forced',
      'critical' || 'important' => 'critical',
      'normal' => 'normal',
      _ => lower,
    };
  }

  static bool isUrgencyToken(String raw) {
    final String lower = raw.trim().toLowerCase();
    return const {'normal', 'critical', 'important', 'forced', 'force'}
        .contains(lower);
  }

  static File releasesJsonFile(String brandId, {Directory? root}) {
    final String base = (root ?? Directory.current).path;
    return File('$base/app_config/brands/$brandId/releases.json');
  }

  static File changelogFile(String brandId, {Directory? root}) {
    final String base = (root ?? Directory.current).path;
    return File('$base/app_config/brands/$brandId/CHANGELOG.md');
  }

  static File brandAppcastFile(String brandId, {Directory? root}) {
    final String base = (root ?? Directory.current).path;
    return File('$base/app_config/brands/$brandId/appcast.xml');
  }

  static BrandReleaseHistory load(String brandId, {Directory? root}) {
    final File file = releasesJsonFile(brandId, root: root);
    if (!file.existsSync()) {
      return BrandReleaseHistory(brandId: brandId);
    }
    final dynamic decoded = jsonDecode(file.readAsStringSync());
    if (decoded is! Map<String, dynamic>) {
      throw FormatException(
        'Invalid releases.json format in ${file.path}: expected JSON object.',
      );
    }
    return BrandReleaseHistory.fromJson(decoded, fallbackBrandId: brandId);
  }

  static String getLatestVersion(String brandId, {Directory? root}) {
    try {
      return load(brandId, root: root).latestVersion;
    } catch (_) {
      return '1.0.0+1';
    }
  }

  /// Writes `releases.json`, regenerates `CHANGELOG.md`, and regenerates
  /// `appcast.xml` inside `app_config/brands/<brand>/`.
  static void saveAndGenerate({
    required BrandReleaseHistory history,
    required String appName,
    String? baseUrl,
    Directory? root,
  }) {
    final File jsonFile = releasesJsonFile(history.brandId, root: root);
    jsonFile.parent.createSync(recursive: true);

    const JsonEncoder encoder = JsonEncoder.withIndent('  ');
    jsonFile.writeAsStringSync('${encoder.convert(history.toJson())}\n');

    final File mdFile = changelogFile(history.brandId, root: root);
    mdFile.writeAsStringSync(
      renderChangelogMarkdown(history: history, appName: appName),
    );

    final File xmlFile = brandAppcastFile(history.brandId, root: root);
    xmlFile.writeAsStringSync(
      renderAppcastXml(history: history, appName: appName, baseUrl: baseUrl),
    );
  }

  /// Validates [history] and returns a list of error messages (empty if valid).
  static List<String> validateHistory(
    BrandReleaseHistory history, {
    required String expectedBrandId,
  }) {
    final List<String> errors = [];
    if (history.brandId != expectedBrandId) {
      errors.add(
        "releases.json brandId '${history.brandId}' does not match '$expectedBrandId'.",
      );
    }
    if (history.maxAppcastItems <= 0) {
      errors.add('maxAppcastItems must be a positive integer.');
    }
    if (history.releases.isEmpty) {
      errors.add('releases list must contain at least one release entry.');
      return errors;
    }

    final Set<String> seenVersions = {};
    final Set<int> seenBuilds = {};
    for (int i = 0; i < history.releases.length; i++) {
      final ReleaseEntry entry = history.releases[i];
      final AppVersionSpec? spec = AppVersionSpec.tryParse(entry.version);
      if (spec == null) {
        errors.add(
          "Release #$i has invalid SemVer '${entry.version}' (expected 'x.y.z+n').",
        );
      } else {
        if (!seenVersions.add(spec.fullVersion)) {
          errors.add("Duplicate release version '${spec.fullVersion}'.");
        }
        if (!seenBuilds.add(spec.build)) {
          errors.add(
            "Duplicate build number '+${spec.build}' found in '${spec.fullVersion}'.",
          );
        }
      }

      if (!validUrgencies.contains(entry.urgency)) {
        errors.add(
          "Release '${entry.version}' has invalid urgency '${entry.urgency}'.",
        );
      }
      if (entry.below != null &&
          AppVersionSpec.tryParse(entry.below!) == null) {
        errors.add(
          "Release '${entry.version}' has invalid below version '${entry.below}'.",
        );
      }
      for (final MapEntry<String, ReleaseArtifact> pEntry
          in entry.platforms.entries) {
        if (pEntry.value.file.isEmpty) {
          errors.add(
            "Release '${entry.version}' (${pEntry.key}) is missing artifact 'file'.",
          );
        }
        if (pEntry.value.length < 0) {
          errors.add(
            "Release '${entry.version}' (${pEntry.key}) has negative 'length'.",
          );
        }
      }
    }

    return errors;
  }

  /// Parses release note text from Notepad or `--notes` into clean bullet items.
  static List<String> parseNotesText(String raw) {
    final String normalized = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
    final List<String> lines = normalized.contains('\n')
        ? normalized.split('\n')
        : normalized.split(';');
    final List<String> result = [];
    for (final String rawLine in lines) {
      String line = rawLine.trim();
      if (line.isEmpty || line.startsWith('#')) {
        continue;
      }
      line = line.replaceFirst(RegExp(r'^[-*•]\s*'), '').trim();
      if (line.isNotEmpty) {
        result.add(line);
      }
    }
    return result;
  }

  /// Computes lowercase SHA-256 hex digest of [file].
  static String computeFileSha256(File file) {
    return sha256.convert(file.readAsBytesSync()).toString().toLowerCase();
  }

  /// Renders human-readable `CHANGELOG.md` from [history].
  static String renderChangelogMarkdown({
    required BrandReleaseHistory history,
    required String appName,
  }) {
    final StringBuffer sb = StringBuffer()
      ..writeln('# Changelog - $appName (${history.brandId})')
      ..writeln()
      ..writeln(
        '<!-- Generated from releases.json. Update via `app_config release --appcast` or edit releases.json. -->',
      )
      ..writeln();

    for (final ReleaseEntry entry in history.releases) {
      final String datePart = entry.date.length >= 10
          ? entry.date.substring(0, 10)
          : entry.date;
      final String urgencyBadge = entry.urgency == 'normal'
          ? ''
          : ' (${entry.urgency.toUpperCase()})';
      final String platformList = entry.platforms.isEmpty
          ? ''
          : ' [${entry.platforms.keys.join(', ')}]';
      sb.writeln('## [${entry.version}] - $datePart$urgencyBadge$platformList');
      if (entry.below != null && entry.below!.isNotEmpty) {
        sb.writeln('> Applies below version `${entry.below}`');
      }
      if (entry.notes.isEmpty) {
        sb.writeln('- Maintenance release');
      } else {
        for (final String note in entry.notes) {
          sb.writeln('- $note');
        }
      }
      sb.writeln();
    }

    return sb.toString();
  }

  /// Renders Sparkle RSS 2.0 `appcast.xml` for Windows artifacts in [history],
  /// compatible with CS Admin's `AppcastDocument.parse(...)`.
  static String renderAppcastXml({
    required BrandReleaseHistory history,
    required String appName,
    String? baseUrl,
  }) {
    final String normalizedBaseUrl = _normalizeBaseUrl(baseUrl);
    final int limit = history.maxAppcastItems;

    final List<({ReleaseEntry entry, ReleaseArtifact artifact})> selected = [];
    for (final ReleaseEntry entry in history.releases) {
      final ReleaseArtifact? artifact = entry.platforms['windows'];
      if (artifact == null || artifact.file.isEmpty) continue;
      if (selected.length >= limit) break;
      selected.add((entry: entry, artifact: artifact));
    }

    final XmlBuilder builder = XmlBuilder();
    builder.processing('xml', 'version="1.0" encoding="utf-8"');
    builder.element(
      'rss',
      attributes: const {
        'version': '2.0',
        'xmlns:sparkle': 'http://www.andymatuschak.org/xml-namespaces/sparkle',
      },
      nest: () {
        builder.element(
          'channel',
          nest: () {
            builder.element('title', nest: appName);
            for (final item in selected) {
              final ReleaseEntry entry = item.entry;
              final ReleaseArtifact artifact = item.artifact;
              final AppVersionSpec spec =
                  AppVersionSpec.tryParse(entry.version) ??
                  const AppVersionSpec(major: 1, minor: 0, patch: 0, build: 1);

              final String htmlNotes = _renderHtmlReleaseNotes(
                shortVersion: spec.shortVersion,
                notes: entry.notes,
              );
              final String enclosureUrl = normalizedBaseUrl.isEmpty
                  ? artifact.file
                  : '$normalizedBaseUrl${artifact.file}';

              final Map<String, String> enclosureAttrs = {
                'url': enclosureUrl,
                'sparkle:version': spec.fullVersion,
                'sparkle:shortVersionString': spec.shortVersion,
                'sparkle:os': 'windows',
                if (artifact.sha256.isNotEmpty)
                  'sparkle:sha256': artifact.sha256,
                if (artifact.ecdsaSignature != null &&
                    artifact.ecdsaSignature!.isNotEmpty)
                  'sparkle:ecdsaSignature': artifact.ecdsaSignature!,
                'length': '${artifact.length}',
                'type': 'application/zip',
              };

              builder.element(
                'item',
                nest: () {
                  builder.element('title', nest: 'Version ${spec.shortVersion}');
                  builder.element(
                    'pubDate',
                    nest: _formatRfc822Utc(entry.date),
                  );
                  builder.element(
                    'description',
                    nest: () => builder.cdata(htmlNotes),
                  );
                  builder.element(
                    'description',
                    attributes: const {'xml:lang': 'en'},
                    nest: () => builder.cdata(htmlNotes),
                  );
                  if (entry.urgency == 'critical' ||
                      entry.urgency == 'forced') {
                    builder.element(
                      'sparkle:criticalUpdate',
                      attributes: {
                        if (entry.below != null && entry.below!.isNotEmpty)
                          'sparkle:version': entry.below!,
                      },
                    );
                  }
                  if (entry.urgency == 'forced') {
                    builder.element(
                      'sparkle:forcedUpdate',
                      attributes: {
                        if (entry.below != null && entry.below!.isNotEmpty)
                          'sparkle:version': entry.below!,
                      },
                    );
                  }
                  builder.element('enclosure', attributes: enclosureAttrs);
                },
              );
            }
          },
        );
      },
    );

    return '${builder.buildDocument().toXmlString(pretty: true, indent: '  ')}\n';
  }

  static String _renderHtmlReleaseNotes({
    required String shortVersion,
    required List<String> notes,
  }) {
    final List<String> effectiveNotes = notes.isEmpty
        ? const ['Maintenance and stability improvements']
        : notes;
    final StringBuffer sb = StringBuffer()
      ..writeln("<h2>What's new in $shortVersion</h2>")
      ..writeln('<ul>');
    for (final String note in effectiveNotes) {
      sb.writeln('<li>${_escapeHtml(note)}</li>');
    }
    sb.write('</ul>');
    return sb.toString();
  }

  static String _escapeHtml(String value) => value
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');

  static String _normalizeBaseUrl(String? baseUrl) {
    final String trimmed = (baseUrl ?? '').trim();
    if (trimmed.isEmpty) return '';
    return trimmed.endsWith('/') ? trimmed : '$trimmed/';
  }

  static String _formatRfc822Utc(String isoDate) {
    final DateTime dt = (DateTime.tryParse(isoDate) ?? DateTime.now()).toUtc();
    const List<String> weekdays = [
      'Mon',
      'Tue',
      'Wed',
      'Thu',
      'Fri',
      'Sat',
      'Sun',
    ];
    const List<String> months = [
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
    String two(int n) => n.toString().padLeft(2, '0');
    return '${weekdays[dt.weekday - 1]}, ${two(dt.day)} ${months[dt.month - 1]} '
        '${dt.year} ${two(dt.hour)}:${two(dt.minute)}:${two(dt.second)} +0000';
  }
}

String? _nonEmptyOrNull(String? value) {
  final String? trimmed = value?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  return trimmed;
}
