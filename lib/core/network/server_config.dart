import 'package:dio/dio.dart';
import 'package:el_csadmin/app_config/app_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ServerAddress {
  const ServerAddress({
    required this.scheme,
    required this.host,
    required this.port,
    required this.path,
  });

  factory ServerAddress.parse(String input, {bool secure = false}) {
    var rest = input.trim();

    var scheme = secure ? 'https' : _defaultScheme;
    final schemeMatch = schemePattern.firstMatch(rest);
    if (schemeMatch != null) {
      scheme = schemeMatch.group(1)!.toLowerCase();
      rest = rest.substring(schemeMatch.end);
    }

    var path = '/';
    final pathStart = rest.indexOf('/');
    if (pathStart != -1) {
      final written = rest.substring(pathStart);
      rest = rest.substring(0, pathStart);
      path = written.endsWith('/') ? written : '$written/';
    }

    var port = '';
    final portMatch = RegExp(r':(\d+)$').firstMatch(rest);
    if (portMatch != null) {
      port = portMatch.group(1)!;
      rest = rest.substring(0, portMatch.start);
    }

    return ServerAddress(scheme: scheme, host: rest, port: port, path: path);
  }

  static final RegExp schemePattern = RegExp(
    r'^(https?)://',
    caseSensitive: false,
  );
  static const String _defaultScheme = 'http';

  // Config saved before the path could be chosen always used this one.
  static const String _legacyPath = '/csAdmin/';

  /// Appcast feed path served from the configured server's origin.
  static const String appcastPath = '/appcast/cs-admin/appcast.xml';

  final String scheme;
  final String host;
  final String port;
  final String path;

  String get authority => port.isNotEmpty ? '$host:$port' : host;

  String get baseUrl => '$scheme://$authority$path';

  Uri? get appcastUri =>
      host.isEmpty ? null : Uri.tryParse('$scheme://$authority$appcastPath');
}

class ServerConfig {
  static const String _schemeKey = 'server_scheme';
  static const String _hostKey = 'server_host';
  static const String _portKey = 'server_port';
  static const String _pathKey = 'server_path';
  static const String _presetIdKey = 'server_preset_id';

  static Future<void> saveServer(String input, {bool secure = false}) async {
    final address = ServerAddress.parse(input, secure: secure);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_schemeKey, address.scheme);
    await prefs.setString(_hostKey, address.host);
    await prefs.setString(_portKey, address.port);
    await prefs.setString(_pathKey, address.path);
    await prefs.remove(_presetIdKey);
  }

  static Future<void> savePreset(BrandServerPreset preset) async {
    final address = ServerAddress.parse(
      preset.address,
      secure: preset.isSecure,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_schemeKey, address.scheme);
    await prefs.setString(_hostKey, address.host);
    await prefs.setString(_portKey, address.port);
    await prefs.setString(_pathKey, address.path);
    await prefs.setString(_presetIdKey, preset.id);
  }

  static Future<String?> getSelectedPresetId() async {
    final preset = await getSelectedPreset();
    return preset?.id;
  }

  static Future<BrandServerPreset?> getSelectedPreset() async {
    final presets = AppConfig.defaultServers;
    if (presets.isEmpty) return null;

    final prefs = await SharedPreferences.getInstance();
    final savedPresetId = (prefs.getString(_presetIdKey) ?? '').trim();
    if (savedPresetId.isNotEmpty) {
      for (final preset in presets) {
        if (preset.id == savedPresetId) return preset;
      }
    }

    final savedHost = (prefs.getString(_hostKey) ?? '').trim();
    if (savedHost.isEmpty) {
      return AppConfig.defaultServer;
    }

    // Legacy / direct address match when no preset ID was recorded.
    final current = await _savedAddress();
    for (final preset in presets) {
      final parsed = ServerAddress.parse(
        preset.address,
        secure: preset.isSecure,
      );
      if (parsed.baseUrl == current.baseUrl) {
        return preset;
      }
    }
    return null;
  }

  static Future<String> getAddressInput() async {
    final address = await _savedAddress();
    if (address.host.isEmpty) return '';
    final path = address.path == '/'
        ? ''
        : address.path.substring(0, address.path.length - 1);
    return '${address.authority}$path';
  }

  static Future<bool> isSecure() async {
    final address = await _savedAddress();
    return address.scheme == 'https';
  }

  static Future<String> getBaseUrl() async {
    final address = await _savedAddress();
    return address.host.isEmpty ? '' : address.baseUrl;
  }

  static Future<Uri?> getAppcastUri() async {
    final selectedPreset = await getSelectedPreset();
    final presetAppcast = (selectedPreset?.appcastUrl ?? '').trim();
    if (presetAppcast.isNotEmpty) {
      final uri = Uri.tryParse(presetAppcast);
      if (uri != null &&
          uri.hasAuthority &&
          uri.host.isNotEmpty &&
          (uri.scheme.toLowerCase() == 'https' ||
              uri.scheme.toLowerCase() == 'http')) {
        return uri;
      }
    }
    final address = await _savedAddress();
    return address.appcastUri;
  }

  static Future<bool> checkConnection({
    String? address,
    bool secure = false,
    Duration timeout = const Duration(seconds: 3),
  }) async {
    final target = address == null
        ? await _savedAddress()
        : ServerAddress.parse(address, secure: secure);

    if (target.host.isEmpty) return false;

    try {
      final dio = Dio(
        BaseOptions(
          connectTimeout: timeout,
          receiveTimeout: timeout,
          sendTimeout: timeout,
        ),
      );
      await dio.get(target.baseUrl);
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

  static Future<bool> hasCustomServer() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getString(_hostKey) ?? '').trim().isNotEmpty;
  }

  static Future<void> resetToDefault() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_schemeKey);
    await prefs.remove(_hostKey);
    await prefs.remove(_portKey);
    await prefs.remove(_pathKey);
    await prefs.remove(_presetIdKey);
  }

  static Future<ServerAddress> _savedAddress() async {
    final prefs = await SharedPreferences.getInstance();
    final savedHost = prefs.getString(_hostKey) ?? '';
    if (savedHost.isNotEmpty) {
      return ServerAddress(
        scheme: prefs.getString(_schemeKey) ?? ServerAddress._defaultScheme,
        host: savedHost,
        port: prefs.getString(_portKey) ?? '',
        path: prefs.getString(_pathKey) ?? ServerAddress._legacyPath,
      );
    }

    final brandDefault = AppConfig.defaultServer;
    if (brandDefault != null && brandDefault.address.trim().isNotEmpty) {
      return ServerAddress.parse(
        brandDefault.address,
        secure: brandDefault.isSecure,
      );
    }

    return const ServerAddress(
      scheme: ServerAddress._defaultScheme,
      host: '',
      port: '',
      path: ServerAddress._legacyPath,
    );
  }
}
