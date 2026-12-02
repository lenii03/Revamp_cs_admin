// Pure Dart (no Flutter imports): also used by the release tools in tool/.
import 'app_version.dart';

/// One release for one platform, read from appcast.xml.
class AppcastRelease {
  final AppVersion version;

  /// `sparkle:shortVersionString`, or the version label.
  final String displayVersion;
  final Uri downloadUrl;
  final String title;

  /// Default notes (description without xml:lang), plain text.
  final String notes;

  /// Language code -> plain text notes.
  final Map<String, String> localizedNotes;
  final Uri? releaseNotesUrl;
  final DateTime? publishedAt;

  /// `length` attribute; 0 when unknown.
  final int sizeInBytes;

  /// Platform written in `sparkle:os`; null means every platform.
  final String? os;
  final bool isCritical;
  final AppVersion? criticalBelow;
  final bool isForced;
  final AppVersion? forcedBelow;

  /// Windows: DER signature, base64 (`sparkle:ecdsaSignature`).
  final String? ecdsaSignature;
  final String? installerArguments;

  const AppcastRelease({
    required this.version,
    required this.displayVersion,
    required this.downloadUrl,
    this.title = '',
    this.notes = '',
    this.localizedNotes = const {},
    this.releaseNotesUrl,
    this.publishedAt,
    this.sizeInBytes = 0,
    this.os,
    this.isCritical = false,
    this.criticalBelow,
    this.isForced = false,
    this.forcedBelow,
    this.ecdsaSignature,
    this.installerArguments,
  });

  /// Forced releases are always critical too.
  bool isCriticalFor(AppVersion current) {
    if (isForcedFor(current)) return true;
    if (!isCritical) return false;
    final below = criticalBelow;
    return below == null ? current < version : current < below;
  }

  /// Without a bound every older version must update; with a bound only
  /// versions below it.
  bool isForcedFor(AppVersion current) {
    if (!isForced) return false;
    final below = forcedBelow;
    return below == null ? current < version : current < below;
  }

  /// Notes in [languageCode] -> default -> English -> the first one.
  String notesFor(String? languageCode) {
    final code = languageCode?.toLowerCase();
    if (code != null) {
      final exact = localizedNotes[code];
      if (exact != null && exact.trim().isNotEmpty) return exact;
    }
    if (notes.trim().isNotEmpty) return notes;
    final english = localizedNotes['en'];
    if (english != null && english.trim().isNotEmpty) return english;
    for (final value in localizedNotes.values) {
      if (value.trim().isNotEmpty) return value;
    }
    return '';
  }

  @override
  String toString() => 'AppcastRelease(${version.full}, os: $os)';
}
