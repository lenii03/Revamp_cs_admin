import 'dart:io';

import 'package:dio/dio.dart';
import 'package:el_csadmin/core/logging/cs_log_interceptor.dart';
import 'package:el_csadmin/core/logging/cs_log_navigator_observer.dart';
import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:el_csadmin/data/local/session_service.dart';
import 'package:el_csadmin/injector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSession implements SessionService {
  @override
  String read(String key) => 'token-123';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late Directory directory;
  late File file;

  Future<List<String>> rows() async {
    await WLog.flush();
    return file.readAsLinesSync();
  }

  setUp(() {
    directory = Directory.systemTemp.createTempSync('cs_log_test');
    file = File('${directory.path}${Platform.pathSeparator}csLog.csv');
    WLog.config(logPath: file.path);
  });

  tearDown(() async {
    await WLog.flush();
    directory.deleteSync(recursive: true);
  });

  test('writes the old csLog header and row format', () async {
    WLog.info(name: LogId.buttonPress, description: 'Click :: x');

    final lines = await rows();
    expect(lines.first, 'Name,Status,Time,Description');
    expect(
      lines[1],
      matches(
        RegExp(r'^ButtonAction,INFO,\d{4}-\d{2}-\d{2}T[^,]+,Click :: x$'),
      ),
    );
  });

  test(
    'keeps one row per entry when the text has commas or newlines',
    () async {
      WLog.error(name: 'n', description: 'a,b\nc');

      final lines = await rows();
      expect(lines, hasLength(2));
      expect(lines[1], endsWith(',aˏ bˏ c'));
    },
  );

  test('replaces the file from a previous app start', () async {
    file.writeAsStringSync('previous run');

    WLog.success(name: 'n');

    final lines = await rows();
    expect(lines, isNot(contains('previous run')));
    expect(lines.first, 'Name,Status,Time,Description');
  });

  test('drops the oldest rows above the limit and keeps the header', () async {
    WLog.config(logPath: file.path, maxLogs: 3);

    for (var i = 0; i < 6; i++) {
      WLog.info(name: 'row$i');
    }

    final lines = await rows();
    expect(lines.first, 'Name,Status,Time,Description');
    expect(lines.length, lessThanOrEqualTo(4));
    expect(lines.last, startsWith('row5,'));
    expect(lines.where((line) => line.startsWith('row0,')), isEmpty);
  });

  test('logged keeps a disabled button disabled', () {
    expect(WLog.logged('id', null), isNull);
  });

  test('logged records the click before running the action', () async {
    var ran = false;
    WLog.logged('ID.Some.Btn', () => ran = true)!();

    expect(ran, isTrue);
    expect((await rows())[1], contains('ButtonAction,INFO'));
    expect((await rows())[1], endsWith(',Click :: ID.Some.Btn'));
  });

  group('API calls', () {
    setUp(() {
      locator.registerSingleton<SessionService>(_FakeSession());
    });

    tearDown(() async {
      await locator.unregister<SessionService>();
    });

    test('logs the request with token, without the body', () async {
      final options = RequestOptions(
        method: 'POST',
        baseUrl: 'http://host/',
        path: 'login',
        queryParameters: {'a': 1},
        data: {'Password': 'secret'},
      );

      CsLogInterceptor().onRequest(options, RequestInterceptorHandler());

      final row = (await rows())[1];
      expect(row, startsWith('Dio::Api,INFO,'));
      expect(row, contains('POST :: http://host/login :: parameter {a: 1}'));
      expect(row, contains('token Bearer token-123'));
      expect(row, isNot(contains('secret')));
    });
  });

  group('windows', () {
    testWidgets('logs only dialogs that carry an old window id', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await tester.pumpWidget(
          MaterialApp(
            navigatorObservers: [CsLogNavigatorObserver()],
            home: Builder(
              builder: (context) => Column(
                children: [
                  TextButton(
                    onPressed: () => showDialog<void>(
                      context: context,
                      routeSettings: const RouteSettings(
                        name: LogId.mdiOnlineAddEdit,
                      ),
                      builder: (_) => const Text('window'),
                    ),
                    child: const Text('named'),
                  ),
                  TextButton(
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) => const Text('confirm'),
                    ),
                    child: const Text('plain'),
                  ),
                ],
              ),
            ),
          ),
        );

        await tester.tap(find.text('plain'));
        await tester.pumpAndSettle();
        Navigator.of(tester.element(find.text('confirm'))).pop();
        await tester.pumpAndSettle();

        await tester.tap(find.text('named'));
        await tester.pumpAndSettle();
        Navigator.of(tester.element(find.text('window'))).pop();
        await tester.pumpAndSettle();

        final lines = await rows();
        expect(lines, hasLength(3));
        expect(
          lines[1],
          endsWith(
            'Open Windows :: ID.CreateOnlineId.Mdi.AddEditOnlineUserDialog',
          ),
        );
        expect(
          lines[2],
          endsWith(
            'Close Windows :: ID.CreateOnlineId.Mdi.AddEditOnlineUserDialog',
          ),
        );
      });
    });
  });
}
