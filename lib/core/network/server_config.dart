import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Server location typed in the configuration dialog.
class ServerAddress {
  const ServerAddress({
    required this.scheme,
    required this.host,
    required this.port,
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

    final pathStart = rest.indexOf('/');
    if (pathStart != -1) rest = rest.substring(0, pathStart);

    var targetPort = port.trim();
    final portMatch = RegExp(r':(\d+)$').firstMatch(rest);
    if (portMatch != null) {
      targetPort = portMatch.group(1)!;
      rest = rest.substring(0, portMatch.start);
    }

    return ServerAddress(scheme: scheme, host: rest, port: targetPort);
  }

  static const String _defaultScheme = 'http';

  final String scheme;
  final String host;
  final String port;

  String get baseUrl => port.isNotEmpty
      ? '$scheme://$host:$port/csAdmin/'
      : '$scheme://$host/csAdmin/';
}

class ServerConfig {
  static const String _schemeKey = 'server_scheme';
  static const String _hostKey = 'server_host';
  static const String _portKey = 'server_port';

  static Future<void> saveServer(String host, String port) async {
    final address = ServerAddress.parse(host, port: port);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_schemeKey, address.scheme);
    await prefs.setString(_hostKey, address.host);
    await prefs.setString(_portKey, address.port);
  }

  static Future<String> getHost() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_hostKey) ?? '';
  }

  static Future<String> getPort() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_portKey) ?? '';
  }

  /// The host as shown in the dialog. Keeps https visible, otherwise saving
  /// the dialog again would move the server back to http.
  static Future<String> getHostInput() async {
    final address = await _savedAddress();
    return address.scheme == 'https'
        ? 'https://${address.host}'
        : address.host;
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
    );
  }
}
