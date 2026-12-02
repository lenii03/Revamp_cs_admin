// Shared helpers for the release tools (pure Dart, no Flutter).
import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Repository root: the folder that holds pubspec.yaml above this script.
Directory findRepoRoot() {
  var dir = File.fromUri(Platform.script).parent;
  for (var i = 0; i < 6; i++) {
    if (File('${dir.path}${Platform.pathSeparator}pubspec.yaml').existsSync()) {
      return dir;
    }
    dir = dir.parent;
  }
  return Directory.current;
}

String joinPath(
  String a, [
  String? b,
  String? c,
  String? d,
  String? e,
  String? f,
]) {
  final sep = Platform.pathSeparator;
  final parts = [a, ?b, ?c, ?d, ?e, ?f];
  return parts
      .map((p) => p.replaceAll('/', sep))
      .reduce((x, y) => x.endsWith(sep) ? '$x$y' : '$x$sep$y');
}

/// Simple `--name value` / `--flag` parser (no package:args).
class ToolArgs {
  final List<String> positional;
  final Map<String, String> options;
  final Set<String> flags;

  ToolArgs._(this.positional, this.options, this.flags);

  factory ToolArgs.parse(
    List<String> args, {
    Set<String> flagNames = const {},
  }) {
    final positional = <String>[];
    final options = <String, String>{};
    final flags = <String>{};
    for (var i = 0; i < args.length; i++) {
      final a = args[i];
      if (!a.startsWith('--')) {
        positional.add(a);
        continue;
      }
      var name = a.substring(2);
      String? value;
      final eq = name.indexOf('=');
      if (eq >= 0) {
        value = name.substring(eq + 1);
        name = name.substring(0, eq);
      }
      if (flagNames.contains(name)) {
        flags.add(name);
        continue;
      }
      if (value == null) {
        if (i + 1 >= args.length) throw ToolException('--$name needs a value');
        value = args[++i];
      }
      options[name] = value;
    }
    return ToolArgs._(positional, options, flags);
  }

  String? operator [](String name) => options[name];
  bool flag(String name) => flags.contains(name);
}

class ToolException implements Exception {
  final String message;
  ToolException(this.message);
  @override
  String toString() => message;
}

/// openssl from --openssl, env OPENSSL, PATH, or Git for Windows.
String findOpenssl([String? explicit]) {
  final candidates = <String>[?explicit, ?Platform.environment['OPENSSL']];
  for (final c in candidates) {
    if (c.isNotEmpty && File(c).existsSync()) return c;
  }
  final exe = Platform.isWindows ? 'openssl.exe' : 'openssl';
  final pathVar = Platform.environment['PATH'] ?? '';
  for (final dir in pathVar.split(Platform.isWindows ? ';' : ':')) {
    if (dir.isEmpty) continue;
    final f = File(joinPath(dir, exe));
    if (f.existsSync()) return f.path;
  }
  if (Platform.isWindows) {
    for (final base in [
      Platform.environment['ProgramFiles'],
      Platform.environment['ProgramFiles(x86)'],
      Platform.environment['LOCALAPPDATA'] == null
          ? null
          : joinPath(Platform.environment['LOCALAPPDATA']!, 'Programs'),
    ]) {
      if (base == null) continue;
      for (final sub in ['Git\\usr\\bin', 'Git\\mingw64\\bin']) {
        final f = File(joinPath(base, sub, exe));
        if (f.existsSync()) return f.path;
      }
    }
  }
  throw ToolException(
    'openssl not found. Install Git for Windows or pass --openssl <path> '
    '(or set OPENSSL).',
  );
}

/// Runs a process, streams its output to the console and [log], and
/// returns the exit code. After the process exits it waits at most 3 s for
/// stdout/stderr to close (MSBuild node reuse can keep the pipes open).
Future<int> runStreaming(
  String executable,
  List<String> args, {
  String? workingDirectory,
  IOSink? log,
  Map<String, String>? environment,
  bool runInShell = false,
}) async {
  final env = {...?environment, 'MSBUILDDISABLENODEREUSE': '1'};
  log?.writeln('> $executable ${args.join(' ')}');
  final process = await Process.start(
    executable,
    args,
    workingDirectory: workingDirectory,
    environment: env,
    runInShell: runInShell,
  );
  final out = process.stdout
      .transform(const Utf8Decoder(allowMalformed: true))
      .listen((s) {
        stdout.write(s);
        log?.write(s);
      });
  final err = process.stderr
      .transform(const Utf8Decoder(allowMalformed: true))
      .listen((s) {
        stderr.write(s);
        log?.write(s);
      });
  final code = await process.exitCode;
  await Future.wait([
    out.asFuture<void>(),
    err.asFuture<void>(),
  ]).timeout(const Duration(seconds: 3), onTimeout: () => const []);
  await out.cancel();
  await err.cancel();
  log?.writeln('< exit code $code');
  return code;
}

/// Runs a short command and returns its result (throws on failure).
ProcessResult runChecked(String executable, List<String> args, {String? what}) {
  final result = Process.runSync(executable, args);
  if (result.exitCode != 0) {
    throw ToolException(
      '${what ?? executable} failed (exit ${result.exitCode}): '
      '${'${result.stderr}'.trim()}',
    );
  }
  return result;
}

/// Writes UTF-8 without BOM.
void writeText(String path, String content) {
  File(path)
    ..parent.createSync(recursive: true)
    ..writeAsStringSync(content, encoding: utf8);
}
