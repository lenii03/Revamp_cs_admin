import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ServerAddress {
  const ServerAddress({
    required this.scheme,
    required this.host,
    required this.port,
    this.path = defaultPath,
  });
  factory ServerAddress.parse(String input, {String port = ''}) {
    var rest = input.trim();

    var scheme = _defaultScheme;
    final schemeMatch = RegExp(
      r'^(https?)://',
      caseSensitive: false,
    ).firstMatch(rest);
    if (schemeMatch != null) {
      scheme = schemeMatch.group(1)!.toLowerCase();
      rest = rest.substring(schemeMatch.end);
    }

    var path = schemeMatch != null ? '/' : defaultPath;
    final pathStart = rest.indexOf('/');
    if (pathStart != -1) {
      final written = rest.substring(pathStart);
      rest = rest.substring(0, pathStart);
      if (written != '/') path = written.endsWith('/') ? written : '$written/';
    }

    var targetPort = port.trim();
    final portMatch = RegExp(r':(\d+)$').firstMatch(rest);
    if (portMatch != null) {
      targetPort = portMatch.group(1)!;
      rest = rest.substring(0, portMatch.start);
    }

    return ServerAddress(
      scheme: scheme,
      host: rest,
      port: targetPort,
      path: path,
    );
  }

  static const String defaultPath = '/csAdmin/';
  static const String _defaultScheme = 'http';

  final String scheme;
  final String host;
  final String port;
  final String path;

  String get baseUrl => port.isNotEmpty
      ? '$scheme://$host:$port$path'
      : '$scheme://$host$path';
}

class ServerConfig {
  static const String _schemeKey = 'server_scheme';
  static const String _hostKey = 'server_host';
  static const String _portKey = 'server_port';
  static const String _pathKey = 'server_path';

  static Future<void> saveServer(String host, String port) async {
    final address = ServerAddress.parse(host, port: port);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_schemeKey, address.scheme);
    await prefs.setString(_hostKey, address.host);
    await prefs.setString(_portKey, address.port);
    await prefs.setString(_pathKey, address.path);
  }

  static Future<String> getHost() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_hostKey) ?? '';
  }

  static Future<String> getPort() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_portKey) ?? '';
  }
  static Future<String> getHostInput() async {
    final address = await _savedAddress();
    final isPlainHost =
        address.scheme == 'http' && address.path == ServerAddress.defaultPath;
    return isPlainHost || address.host.isEmpty
        ? address.host
        : '${address.scheme}://${address.host}${address.path}';
  }

  static Future<String> getBaseUrl() async {
    final address = await _savedAddress();
    return address.host.isEmpty ? '' : address.baseUrl;
  }

  static Future<bool> checkConnection({
    String? host,
    String? port,
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final address = host == null
        ? await _savedAddress()
        : ServerAddress.parse(host, port: port ?? await getPort());

    if (address.host.isEmpty) return false;

    try {
      final dio = Dio(
        BaseOptions(
          connectTimeout: timeout,
          receiveTimeout: timeout,
          sendTimeout: timeout,
        ),
      );
      await dio.get(address.baseUrl);
      return true;
    } on DioException catch (e) {
      if (e.response != null || e.type == DioExceptionType.badResponse) {
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  static Future<ServerAddress> _savedAddress() async {
    final prefs = await SharedPreferences.getInstance();
    return ServerAddress(
      scheme: prefs.getString(_schemeKey) ?? ServerAddress._defaultScheme,
      host: prefs.getString(_hostKey) ?? '',
      port: prefs.getString(_portKey) ?? '',
      path: prefs.getString(_pathKey) ?? ServerAddress.defaultPath,
    );
  }
}
