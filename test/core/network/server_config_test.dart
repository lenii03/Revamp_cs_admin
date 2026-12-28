import 'dart:io';

import 'package:el_csadmin/app_config/app_config.dart';
import 'package:el_csadmin/app_config/configs/rendezvous_config.dart';
import 'package:el_csadmin/core/network/server_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestBrandWithPresets extends BrandConfig {
  _TestBrandWithPresets(this._servers);

  final List<BrandServerPreset> _servers;

  @override
  String get brandId => 'test_presets';

  @override
  String get securitiesCode => 'TP';

  @override
  String get securitiesName => 'Test Presets';

  @override
  String get bundleId => 'com.test.presets';

  @override
  String get innoSetupAppId => '{{22222222-2222-2222-2222-222222222222}';

  @override
  List<BrandServerPreset> get defaultServers => _servers;
}

void main() {
  setUp(() {
    AppConfig.overrideConfig = RendezvousConfig();
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() => AppConfig.overrideConfig = null);

  group('ServerAddress.parse', () {
    test('uses the address as written, on http by default', () {
      final address = ServerAddress.parse('192.168.3.61:8080');

      expect(address.scheme, 'http');
      expect(address.host, '192.168.3.61');
      expect(address.port, '8080');
      expect(address.baseUrl, 'http://192.168.3.61:8080/');
    });

    test('uses https when the connection is secure', () {
      expect(
        ServerAddress.parse('server.id:29001', secure: true).baseUrl,
        'https://server.id:29001/',
      );
    });

    test('keeps a written path', () {
      for (final input in [
        '115.85.84.52:9001/csAdmin',
        '115.85.84.52:9001/csAdmin/',
      ]) {
        expect(
          ServerAddress.parse(input).baseUrl,
          'http://115.85.84.52:9001/csAdmin/',
        );
      }
    });

    test('a pasted scheme wins over the secure option', () {
      expect(
        ServerAddress.parse('HTTPS://server.id:29001/').baseUrl,
        'https://server.id:29001/',
      );
      expect(
        ServerAddress.parse('http://server.id', secure: true).baseUrl,
        'http://server.id/',
      );
    });

    test('leaves the port out when there is none', () {
      expect(ServerAddress.parse('server.id').baseUrl, 'http://server.id/');
    });

    test('has no host when only a scheme or spaces are written', () {
      expect(ServerAddress.parse('https://').host, isEmpty);
      expect(ServerAddress.parse('   ').host, isEmpty);
      expect(ServerAddress.parse(':8080').host, isEmpty);
    });

    test('derives appcastUri from origin regardless of server path', () {
      expect(
        ServerAddress.parse('115.85.84.52:9001/csAdmin').appcastUri,
        Uri.parse('http://115.85.84.52:9001/appcast/cs-admin/appcast.xml'),
      );
      expect(
        ServerAddress.parse('server.id:29001', secure: true).appcastUri,
        Uri.parse('https://server.id:29001/appcast/cs-admin/appcast.xml'),
      );
      expect(ServerAddress.parse('   ').appcastUri, isNull);
    });
  });

  group('ServerConfig', () {
    test('has no base url when nothing is saved', () async {
      expect(await ServerConfig.getBaseUrl(), isEmpty);
      expect(await ServerConfig.getAddressInput(), isEmpty);
      expect(await ServerConfig.isSecure(), isFalse);
      expect(await ServerConfig.getAppcastUri(), isNull);
    });

    test('saves the address and the secure option', () async {
      await ServerConfig.saveServer('server.id:29001', secure: true);

      expect(await ServerConfig.getBaseUrl(), 'https://server.id:29001/');
      expect(await ServerConfig.getAddressInput(), 'server.id:29001');
      expect(await ServerConfig.isSecure(), isTrue);
      expect(
        await ServerConfig.getAppcastUri(),
        Uri.parse('https://server.id:29001/appcast/cs-admin/appcast.xml'),
      );
    });

    test('saving again what the dialog shows keeps the address', () async {
      for (final address in [
        'http://192.168.3.61:8080/',
        'http://115.85.84.52:9001/csAdmin/',
        'https://server.id:29001/',
        'https://server.id/api/v1/',
      ]) {
        await ServerConfig.saveServer(address);

        await ServerConfig.saveServer(
          await ServerConfig.getAddressInput(),
          secure: await ServerConfig.isSecure(),
        );
        expect(await ServerConfig.getBaseUrl(), address);
      }
    });

    test('config saved before https existed keeps http and csAdmin', () async {
      SharedPreferences.setMockInitialValues({
        'server_host': '115.85.84.52',
        'server_port': '9001',
      });

      expect(
        await ServerConfig.getBaseUrl(),
        'http://115.85.84.52:9001/csAdmin/',
      );
      expect(
        await ServerConfig.getAddressInput(),
        '115.85.84.52:9001/csAdmin',
      );
      expect(await ServerConfig.isSecure(), isFalse);
    });

    test('config saved with its own path keeps it', () async {
      SharedPreferences.setMockInitialValues({
        'server_scheme': 'http',
        'server_host': '192.168.3.61',
        'server_port': '8080',
        'server_path': '/',
      });

      expect(await ServerConfig.getBaseUrl(), 'http://192.168.3.61:8080/');
      expect(await ServerConfig.getAddressInput(), '192.168.3.61:8080');
    });
  });

  group('ServerConfig.checkConnection', () {
    late HttpServer server;
    late List<String> paths;

    setUp(() async {
      paths = [];
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) {
        paths.add(request.uri.path);
        request.response.statusCode = 404;
        request.response.close();
      });
    });

    tearDown(() => server.close(force: true));

    test('requests the address as written', () async {
      final ok = await ServerConfig.checkConnection(
        address: '127.0.0.1:${server.port}/csAdmin',
      );

      expect(ok, isTrue);
      expect(paths, ['/csAdmin/']);
    });

    test('fails when secure is used on a port that only speaks http', () async {
      final ok = await ServerConfig.checkConnection(
        address: '127.0.0.1:${server.port}',
        secure: true,
      );

      expect(ok, isFalse);
    });

    test('uses the saved address when none is given', () async {
      await ServerConfig.saveServer('127.0.0.1:${server.port}');

      expect(await ServerConfig.checkConnection(), isTrue);
      expect(paths, ['/']);
    });

    test('fails without a host', () async {
      expect(await ServerConfig.checkConnection(address: ' '), isFalse);
    });
  });

  group('ServerConfig with AppConfig presets', () {
    test('uses preset appcastUrl override when present, else origin path', () async {
      const primary = BrandServerPreset(
        id: 'primary',
        name: 'Primary',
        address: 'cs.example.com:29001/csAdmin',
        isSecure: true,
        isDefault: true,
        appcastUrl: 'https://cdn.example.com/custom/appcast.xml',
      );
      const uat = BrandServerPreset(
        id: 'uat',
        name: 'UAT',
        address: '192.168.10.20:8080/csAdmin',
        isSecure: false,
      );
      AppConfig.overrideConfig = _TestBrandWithPresets(const [primary, uat]);

      // Nothing saved yet -> falls back to default preset.
      expect(await ServerConfig.getSelectedPresetId(), 'primary');
      expect(
        await ServerConfig.getAppcastUri(),
        Uri.parse('https://cdn.example.com/custom/appcast.xml'),
      );

      // Save UAT preset (no appcastUrl override) -> derives from origin.
      await ServerConfig.savePreset(uat);
      expect(await ServerConfig.getSelectedPresetId(), 'uat');
      expect(
        await ServerConfig.getAppcastUri(),
        Uri.parse('http://192.168.10.20:8080/appcast/cs-admin/appcast.xml'),
      );

      // Save custom server -> clears preset selection.
      await ServerConfig.saveServer('10.0.0.5:9000/csAdmin');
      expect(await ServerConfig.getSelectedPresetId(), isNull);
      expect(
        await ServerConfig.getAppcastUri(),
        Uri.parse('http://10.0.0.5:9000/appcast/cs-admin/appcast.xml'),
      );
    });
  });
}
