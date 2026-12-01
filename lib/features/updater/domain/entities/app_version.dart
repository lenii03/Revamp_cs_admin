// Pure Dart (no Flutter imports): also used by the release tools in tool/.

/// Application version: semantic part (`1.2.3`) plus an optional build
/// number (`+45`). Semver is compared first, then the build number.
class AppVersion implements Comparable<AppVersion> {
  final List<int> parts;
  final int build;

  AppVersion(List<int> parts, {this.build = 0})
    : parts = List.unmodifiable(_normalize(parts));

  /// Parses `"1.2.3+45"`, `"1.2.3"`, or a build number alone (`"45"`)
  /// together with [shortVersion] (`"1.2.3"`, Sparkle style).
  /// Pre-release suffixes (`-beta`) are ignored. Returns null when invalid.
  static AppVersion? tryParse(String? input, {String? shortVersion}) {
    final raw = input?.trim() ?? '';
    if (raw.isEmpty) return null;

    final short = shortVersion?.trim() ?? '';
    if (short.isNotEmpty && RegExp(r'^\d+$').hasMatch(raw)) {
      final base = tryParse(short);
      if (base == null) return null;
      return AppVersion(base.parts, build: int.parse(raw));
    }

    var text = raw;
    if (text.startsWith('v') || text.startsWith('V')) text = text.substring(1);
    var build = 0;
    final plus = text.indexOf('+');
    if (plus >= 0) {
      final b = int.tryParse(text.substring(plus + 1).trim());
      if (b == null || b < 0) return null;
      build = b;
      text = text.substring(0, plus);
    }
    final dash = text.indexOf('-');
    if (dash >= 0) text = text.substring(0, dash);

    final pieces = text.split('.');
    final parts = <int>[];
    for (final piece in pieces) {
      final value = int.tryParse(piece.trim());
      if (value == null || value < 0) return null;
      parts.add(value);
    }
    if (parts.isEmpty) return null;
    return AppVersion(parts, build: build);
  }

  static AppVersion parse(String input, {String? shortVersion}) {
    final version = tryParse(input, shortVersion: shortVersion);
    if (version == null) throw FormatException('Invalid version', input);
    return version;
  }

  static List<int> _normalize(List<int> parts) {
    final list = [...parts];
    while (list.length < 3) {
      list.add(0);
    }
    return list;
  }

  int get major => parts[0];
  int get minor => parts[1];
  int get patch => parts[2];

  /// `1.2.3`
  String get shortLabel => parts.join('.');

  /// `1.2.3 (45)`, or `1.2.3` without a build number.
  String get label => build > 0 ? '$shortLabel ($build)' : shortLabel;

  /// `1.2.3+45`: the form written to appcast and pubspec.
  String get full => build > 0 ? '$shortLabel+$build' : shortLabel;

  /// Same semver with patch + 1 and build + 1.
  AppVersion nextPatch() =>
      AppVersion([major, minor, patch + 1], build: build + 1);

  int compareSemver(AppVersion other) {
    final length = parts.length > other.parts.length
        ? parts.length
        : other.parts.length;
    for (var i = 0; i < length; i++) {
      final a = i < parts.length ? parts[i] : 0;
      final b = i < other.parts.length ? other.parts[i] : 0;
      if (a != b) return a.compareTo(b);
    }
    return 0;
  }

  @override
  int compareTo(AppVersion other) {
    final semver = compareSemver(other);
    if (semver != 0) return semver;
    return build.compareTo(other.build);
  }

  bool operator >(AppVersion other) => compareTo(other) > 0;
  bool operator <(AppVersion other) => compareTo(other) < 0;
  bool operator >=(AppVersion other) => compareTo(other) >= 0;
  bool operator <=(AppVersion other) => compareTo(other) <= 0;

  @override
  bool operator ==(Object other) =>
      other is AppVersion && compareTo(other) == 0;

  @override
  int get hashCode {
    final trimmed = [...parts];
    while (trimmed.length > 1 && trimmed.last == 0) {
      trimmed.removeLast();
    }
    return Object.hash(Object.hashAll(trimmed), build);
  }

  @override
  String toString() => full;
}
