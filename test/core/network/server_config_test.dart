import 'dart:io';

import 'package:el_csadmin/core/network/server_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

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
  });

  group('ServerConfig', () {
    test('has no base url when nothing is saved', () async {
      expect(await ServerConfig.getBaseUrl(), isEmpty);
      expect(await ServerConfig.getAddressInput(), isEmpty);
      expect(await ServerConfig.isSecure(), isFalse);
    });

    test('saves the address and the secure option', () async {
      await ServerConfig.saveServer('server.id:29001', secure: true);

      expect(await ServerConfig.getBaseUrl(), 'https://server.id:29001/');
      expect(await ServerConfig.getAddressInput(), 'server.id:29001');
      expect(await ServerConfig.isSecure(), isTrue);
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
}
