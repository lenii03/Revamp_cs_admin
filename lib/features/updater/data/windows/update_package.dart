import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as p;

/// Unpacks a verified update zip into a staging payload directory, skipping
/// files that are already identical in the installed app directory (like OLT).
class UpdatePackage {
  const UpdatePackage._();

  /// Files every complete app folder has, besides the exe.
  static const requiredFiles = ['flutter_windows.dll', r'data\app.so'];

  /// Unpacks changed files from [zipPath] into [targetDir], replacing
  /// [targetDir]. A single wrapper folder inside the zip is dropped, so
  /// [exeName] is at the top level of the payload.
  ///
  /// When [appDir] is provided, files that are byte-for-byte identical to the
  /// installed copy are skipped so the restart only touches changed files.
  /// Completeness ([exeName] and [requiredFiles]) is always verified against
  /// the archive entries before writing anything.
  ///
  /// Returns the sorted Windows-style relative paths of all extracted files.
  /// Throws [FormatException] for an unsafe or incomplete package; [targetDir]
  /// is removed on error.
  static Future<List<String>> extract({
    required String zipPath,
    required String targetDir,
    required String exeName,
    String appDir = '',
  }) => Isolate.run(
    () => _extract(zipPath, targetDir, exeName, appDir),
  );

  static Future<List<String>> _extract(
    String zipPath,
    String targetDir,
    String exeName,
    String appDir,
  ) async {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(await File(zipPath).readAsBytes());
    } catch (e) {
      throw FormatException('update package is corrupted: $e');
    }

    final files = <String, ArchiveFile>{};
    for (final entry in archive.files) {
      if (entry.isSymbolicLink) {
        throw FormatException('link in update package: ${entry.name}');
      }
      final name = entry.name.replaceAll(r'\', '/');
      if (!entry.isFile || name.endsWith('/')) continue;
      if (!isSafePath(name)) {
        throw FormatException('unsafe path in update package: ${entry.name}');
      }
      files[name] = entry;
    }

    final prefix = _appPrefix(files.keys, exeName);
    if (prefix == null) {
      throw const FormatException('update package does not contain the app');
    }

    final relativeEntries = <String, ArchiveFile>{};
    final lowerNames = <String>{};
    for (final MapEntry(key: name, value: entry) in files.entries) {
      if (!name.startsWith(prefix)) continue;
      final rel = name.substring(prefix.length);
      if (rel.isEmpty) continue;
      relativeEntries[rel] = entry;
      lowerNames.add(rel.toLowerCase());
    }

    for (final required in [exeName, ...requiredFiles]) {
      final normalized = required.replaceAll(r'\', '/').toLowerCase();
      if (!lowerNames.contains(normalized)) {
        throw FormatException('update package is incomplete: no $required');
      }
    }

    final target = Directory(targetDir);
    if (await target.exists()) await target.delete(recursive: true);
    try {
      await target.create(recursive: true);
      final stagedPaths = <String>[];
      for (final MapEntry(key: rel, value: entry) in relativeEntries.entries) {
        final segments = rel.split('/');
        final content = entry.readBytes() ?? Uint8List(0);

        if (appDir.isNotEmpty) {
          final installed = File(p.joinAll([appDir, ...segments]));
          if (await _isIdentical(installed, content)) {
            continue;
          }
        }

        final out = File(p.joinAll([targetDir, ...segments]));
        await out.parent.create(recursive: true);
        await out.writeAsBytes(content, flush: true);
        stagedPaths.add(segments.join(r'\'));
      }
      stagedPaths.sort();
      return stagedPaths;
    } catch (_) {
      try {
        if (await target.exists()) await target.delete(recursive: true);
      } on FileSystemException {
        // The next update removes it.
      }
      rethrow;
    }
  }

  static Future<bool> _isIdentical(File installed, Uint8List candidate) async {
    try {
      if (!await installed.exists()) return false;
      if (await installed.length() != candidate.length) return false;
      final existing = await installed.readAsBytes();
      if (existing.length != candidate.length) return false;
      for (var i = 0; i < existing.length; i++) {
        if (existing[i] != candidate[i]) return false;
      }
      return true;
    } on FileSystemException {
      return false;
    }
  }

  /// `''` when the exe is at the top, `'folder/'` when it is one level down,
  /// null when it is not found.
  static String? _appPrefix(Iterable<String> names, String exeName) {
    final exe = exeName.toLowerCase();
    String? nested;
    for (final name in names) {
      final segments = name.split('/');
      if (segments.last.toLowerCase() != exe) continue;
      if (segments.length == 1) return '';
      if (segments.length == 2) nested ??= '${segments.first}/';
    }
    return nested;
  }

  /// False for absolute paths, drive letters, streams and `..`.
  static bool isSafePath(String name) =>
      name.isNotEmpty &&
      !name.contains(':') &&
      !name.startsWith('/') &&
      name.split('/').every((s) => s.isNotEmpty && s != '.' && s != '..');

  /// Whether [pathA] and [pathB] reside on the same Windows drive or UNC share,
  /// meaning files can be atomically moved (`move /Y`) without copying bytes
  /// across volumes.
  static bool isSameVolume(String pathA, String pathB) {
    final rootA = p.windows
        .rootPrefix(pathA.replaceAll('/', r'\'))
        .trim()
        .toLowerCase();
    final rootB = p.windows
        .rootPrefix(pathB.replaceAll('/', r'\'))
        .trim()
        .toLowerCase();
    return rootA.isNotEmpty && rootA == rootB;
  }
}
