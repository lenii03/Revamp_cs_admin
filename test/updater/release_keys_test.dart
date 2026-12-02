import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/src/appcast_tool.dart';
import '../../tool/src/tool_io.dart';

void main() {
  late Directory repo;
  late AppcastTool tool;
  final hasOpenssl = () {
    try {
      findOpenssl();
      return true;
    } catch (_) {
      return false;
    }
  }();

  setUp(() {
    repo = Directory.systemTemp.createTempSync('release_keys_test');
    tool = AppcastTool(repo);
  });
  tearDown(() => repo.deleteSync(recursive: true));

  test('first release: creates private key and public asset', () {
    expect(tool.ensureWindowsKeys(), isTrue);
    expect(File(tool.defaultPrivateKey).existsSync(), isTrue);
    expect(File(tool.publicKeyAsset).existsSync(), isTrue);
    // Second call keeps the same key.
    final before = File(tool.defaultPrivateKey).readAsStringSync();
    expect(tool.ensureWindowsKeys(), isFalse);
    expect(File(tool.defaultPrivateKey).readAsStringSync(), before);
  }, skip: hasOpenssl ? false : 'openssl not found');

  test('public key missing: rebuilt from the private key', () {
    tool.ensureWindowsKeys();
    final pub = File(tool.publicKeyAsset).readAsStringSync();
    File(tool.publicKeyAsset).deleteSync();
    expect(tool.ensureWindowsKeys(), isFalse);
    expect(File(tool.publicKeyAsset).readAsStringSync().trim(), pub.trim());
  }, skip: hasOpenssl ? false : 'openssl not found');

  test('private key missing but app ships a public key: refuses', () {
    File(tool.publicKeyAsset)
      ..parent.createSync(recursive: true)
      ..writeAsStringSync('-----BEGIN PUBLIC KEY-----\n');
    expect(tool.ensureWindowsKeys, throwsA(isA<ToolException>()));
    expect(File(tool.defaultPrivateKey).existsSync(), isFalse);
  });
}
