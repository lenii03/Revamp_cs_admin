// Local stand-in for the update server (pure Dart, no Flutter).
//
//   dart run tool/mock_update_server.dart [--root <folder>] [--port 5500]
//       [--host 127.0.0.1]
//
// Serves files from <root> (GET / HEAD) and stores uploads (PUT), like the
// real update server, so release -> upload -> auto update can be tested on
// one PC. Any user and password are accepted. Builds with config/local.json
// read APPCAST_URL from here:
//
//   appcast : http://127.0.0.1:5500/cs-admin/appcast.xml
//   file    : <root>\cs-admin\appcast.xml
//
// Use --host 0.0.0.0 so other PCs can reach it (build with a config whose
// APPCAST_URL uses this PC's IP; config/prod.json is the real server).
import 'dart:io';

import 'src/tool_io.dart';

Future<void> main(List<String> arguments) async {
  final ToolArgs args;
  try {
    args = ToolArgs.parse(arguments);
  } on ToolException catch (e) {
    stderr.writeln('ERROR: ${e.message}');
    exitCode = 64;
    return;
  }
  final root = Directory(
    args['root'] ?? joinPath(findRepoRoot().path, 'dist', 'mock_server'),
  ).absolute;
  root.createSync(recursive: true);
  final port = int.tryParse(args['port'] ?? '5500') ?? 5500;
  final host = args['host'] ?? '127.0.0.1';

  final server = await HttpServer.bind(host, port);
  stdout.writeln('Mock update server');
  stdout.writeln('  Folder : ${root.path}');
  stdout.writeln('  URL    : http://$host:$port/');
  stdout.writeln('Press Ctrl+C to stop.\n');

  await for (final request in server) {
    try {
      await _handle(request, root);
    } catch (e) {
      stderr.writeln('  error: $e');
      try {
        request.response.statusCode = HttpStatus.internalServerError;
        await request.response.close();
      } catch (_) {}
    }
  }
}

Future<void> _handle(HttpRequest request, Directory root) async {
  final response = request.response;
  final segments = request.uri.pathSegments.where((s) => s.isNotEmpty);
  if (segments.any((s) => s == '..' || s.contains('\\') || s.contains(':'))) {
    response.statusCode = HttpStatus.badRequest;
    await response.close();
    _log(request, HttpStatus.badRequest);
    return;
  }
  final file = File(joinPath(root.path, segments.join('/')));

  switch (request.method) {
    case 'GET':
    case 'HEAD':
      if (segments.isEmpty || !file.existsSync()) {
        response.statusCode = HttpStatus.notFound;
        await response.close();
        _log(request, HttpStatus.notFound);
        return;
      }
      final length = file.lengthSync();
      response.headers
        ..contentType = _contentType(file.path)
        ..contentLength = length
        ..set(HttpHeaders.cacheControlHeader, 'no-cache');
      if (request.method == 'GET') {
        await response.addStream(file.openRead());
      }
      await response.close();
      _log(request, HttpStatus.ok, length);
    case 'PUT':
      if (segments.isEmpty) {
        response.statusCode = HttpStatus.badRequest;
        await response.close();
        _log(request, HttpStatus.badRequest);
        return;
      }
      file.parent.createSync(recursive: true);
      final part = File('${file.path}.uploading');
      final sink = part.openWrite();
      await sink.addStream(request);
      await sink.close();
      if (file.existsSync()) file.deleteSync();
      part.renameSync(file.path);
      response.statusCode = HttpStatus.created;
      await response.close();
      _log(request, HttpStatus.created, file.lengthSync());
    default:
      response.statusCode = HttpStatus.methodNotAllowed;
      await response.close();
      _log(request, HttpStatus.methodNotAllowed);
  }
}

ContentType _contentType(String path) {
  final lower = path.toLowerCase();
  if (lower.endsWith('.xml')) return ContentType('application', 'xml');
  if (lower.endsWith('.zip')) return ContentType('application', 'zip');
  if (lower.endsWith('.html')) return ContentType.html;
  if (lower.endsWith('.txt') || lower.endsWith('.md')) return ContentType.text;
  return ContentType.binary;
}

void _log(HttpRequest request, int status, [int? bytes]) {
  final time = DateTime.now().toIso8601String().substring(11, 19);
  stdout.writeln(
    '$time ${request.method.padRight(4)} ${request.uri.path} -> $status'
    '${bytes == null ? '' : ' ($bytes B)'}',
  );
}
