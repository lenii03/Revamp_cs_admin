import 'dart:io';

import 'package:el_csadmin/core/network/server_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('ServerAddress.parse', () {
    test('keeps plain hosts on http like old CS Admin', () {
      final address = ServerAddress.parse('115.85.84.52', port: '9001');

      expect(address.scheme, 'http');
      expect(address.host, '115.85.84.52');
      expect(address.port, '9001');
      expect(address.baseUrl, 'http://115.85.84.52:9001/csAdmin/');
    });

    test('reads scheme, host and port from a full address', () {
      final address = ServerAddress.parse(
        'https://greenvest.evergreensekuritas.co.id:29001/',
      );

      expect(address.scheme, 'https');
      expect(address.host, 'greenvest.evergreensekuritas.co.id');
      expect(address.port, '29001');
      expect(
        address.baseUrl,
        'https://greenvest.evergreensekuritas.co.id:29001/',
      );
    });

    test('uses the port field when the address has no port', () {
      final address = ServerAddress.parse('https://server.id', port: '29001');

      expect(address.baseUrl, 'https://server.id:29001/');
    });

    test('prefers the port written in the address over a stale field', () {
      final address = ServerAddress.parse('https://server.id:29001', port: '9001');

      expect(address.port, '29001');
    });

    test('leaves the port out when there is none', () {
      expect(
        ServerAddress.parse('https://server.id').baseUrl,
        'https://server.id/',
      );
    });

    test('uses the path written in a full address as is', () {
      expect(
        ServerAddress.parse('https://server.id:29001/csAdmin/').baseUrl,
        'https://server.id:29001/csAdmin/',
      );
      expect(
        ServerAddress.parse('https://server.id:29001/api/v1').baseUrl,
        'https://server.id:29001/api/v1/',
      );
    });

    test('adds csAdmin only when the address has no scheme', () {
      expect(
        ServerAddress.parse('server.id', port: '9001').baseUrl,
        'http://server.id:9001/csAdmin/',
      );
      expect(
        ServerAddress.parse('server.id:9001/').baseUrl,
        'http://server.id:9001/csAdmin/',
      );
      expect(
        ServerAddress.parse('http://server.id:9001').baseUrl,
        'http://server.id:9001/',
      );
    });

    test('accepts any letter case and surrounding spaces in the scheme', () {
      final address = ServerAddress.parse('  HTTPS://server.id  ');

      expect(address.scheme, 'https');
      expect(address.host, 'server.id');
    });

    test('has no host when only a scheme is written', () {
      expect(ServerAddress.parse('https://').host, isEmpty);
      expect(ServerAddress.parse('   ').host, isEmpty);
    });
  });

  group('ServerConfig', () {
    test('saves a full address and builds the https base url', () async {
      await ServerConfig.saveServer(
        'https://greenvest.evergreensekuritas.co.id:29001/',
        '',
      );

      expect(await ServerConfig.getHost(), 'greenvest.evergreensekuritas.co.id');
      expect(await ServerConfig.getPort(), '29001');
      expect(
        await ServerConfig.getBaseUrl(),
        'https://greenvest.evergreensekuritas.co.id:29001/',
      );
    });

    test('config saved before https existed stays on http', () async {
      SharedPreferences.setMockInitialValues({
        'server_host': '115.85.84.52',
        'server_port': '9001',
      });

      expect(
        await ServerConfig.getBaseUrl(),
        'http://115.85.84.52:9001/csAdmin/',
      );
      expect(await ServerConfig.getHostInput(), '115.85.84.52');
    });

    test('saving a plain host after https goes back to http', () async {
      await ServerConfig.saveServer('https://server.id', '29001');
      await ServerConfig.saveServer('115.85.84.52', '9001');

      expect(
        await ServerConfig.getBaseUrl(),
        'http://115.85.84.52:9001/csAdmin/',
      );
    });

    test('shows the scheme again so saving the dialog keeps https', () async {
      await ServerConfig.saveServer('https://server.id:29001', '');

      final input = await ServerConfig.getHostInput();
      expect(input, 'https://server.id/');

      await ServerConfig.saveServer(input, await ServerConfig.getPort());
      expect(await ServerConfig.getBaseUrl(), 'https://server.id:29001/');
    });

    test('shows the address so saving the dialog keeps its path', () async {
      for (final address in [
        'https://server.id:29001/csAdmin/',
        'http://server.id:9001/',
        'http://server.id:9001/api/',
      ]) {
        await ServerConfig.saveServer(address, '');

        await ServerConfig.saveServer(
          await ServerConfig.getHostInput(),
          await ServerConfig.getPort(),
        );
        expect(await ServerConfig.getBaseUrl(), address);
      }
    });

    test('shows a plain host for the old http csAdmin address', () async {
      await ServerConfig.saveServer('115.85.84.52', '9001');

      expect(await ServerConfig.getHostInput(), '115.85.84.52');
    });

    test('https saved before paths existed keeps csAdmin', () async {
      SharedPreferences.setMockInitialValues({
        'server_scheme': 'https',
        'server_host': 'server.id',
        'server_port': '29001',
      });

      expect(await ServerConfig.getBaseUrl(), 'https://server.id:29001/csAdmin/');
    });

    test('has no base url when nothing is saved', () async {
      expect(await ServerConfig.getBaseUrl(), isEmpty);
    });
  });

  group('ServerConfig.checkConnection', () {
    late HttpServer server;

    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) {
        request.response.statusCode = 404;
        request.response.close();
      });
    });

    tearDown(() => server.close(force: true));

    test('accepts a full address in the host field', () async {
      final ok = await ServerConfig.checkConnection(
        host: 'http://127.0.0.1:${server.port}/',
        port: '',
      );

      expect(ok, isTrue);
    });

    test('fails when https is used on a port that only speaks http', () async {
      final ok = await ServerConfig.checkConnection(
        host: 'https://127.0.0.1:${server.port}',
        port: '',
      );

      expect(ok, isFalse);
    });

    test('uses the saved scheme when no host is given', () async {
      await ServerConfig.saveServer('https://127.0.0.1:${server.port}', '');

      expect(await ServerConfig.checkConnection(), isFalse);
    });

    test('fails without a host', () async {
      expect(await ServerConfig.checkConnection(host: 'https://'), isFalse);
    });
  });
}
