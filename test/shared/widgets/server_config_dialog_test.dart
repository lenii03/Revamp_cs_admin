import 'dart:io';

import 'package:el_csadmin/core/network/server_config.dart';
import 'package:el_csadmin/data/remote/dio_client.dart';
import 'package:el_csadmin/injector.dart';
import 'package:el_csadmin/shared/widgets/server_config_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> openDialog(
    WidgetTester tester, {
    bool isDismissible = false,
  }) async {
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      // The test font is wider than the real one, so the dialog buttons need
      // smaller text to fit its fixed width.
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(0.55)),
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () =>
                    ServerConfigDialog.show(
                      context,
                      isDismissible: isDismissible,
                    ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await settle(tester);
  }

  String addressText(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField)).controller!.text;

  bool isSecure(WidgetTester tester) =>
      tester.widget<Checkbox>(find.byType(Checkbox)).value!;

  testWidgets('cannot be cancelled while no server is saved', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await openDialog(tester, isDismissible: true);

    expect(find.text('Cancel'), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(tester);
    expect(find.text('Server Configuration'), findsOneWidget);
  });

  testWidgets('can be cancelled once a server is saved', (tester) async {
    SharedPreferences.setMockInitialValues({'server_host': '192.168.3.61'});
    await openDialog(tester, isDismissible: true);

    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(find.text('Server Configuration'), findsNothing);
  });

  testWidgets('has one field for host and port', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await openDialog(tester);

    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Server Host & Port'), findsOneWidget);
    expect(isSecure(tester), isFalse);
  });

  testWidgets('shows the saved address and secure option', (tester) async {
    SharedPreferences.setMockInitialValues({
      'server_scheme': 'https',
      'server_host': 'server.id',
      'server_port': '29001',
      'server_path': '/',
    });
    await openDialog(tester);

    expect(addressText(tester), 'server.id:29001');
    expect(isSecure(tester), isTrue);
  });

  testWidgets('a pasted scheme moves to the secure option', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await openDialog(tester);

    await tester.enterText(find.byType(TextField), 'https://server.id:29001/');
    await tester.pump();
    expect(addressText(tester), 'server.id:29001/');
    expect(isSecure(tester), isTrue);

    await tester.enterText(find.byType(TextField), 'http://server.id');
    await tester.pump();
    expect(addressText(tester), 'server.id');
    expect(isSecure(tester), isFalse);
  });

  testWidgets('tapping the secure label toggles it', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await openDialog(tester);

    await tester.tap(find.text('Use Secure Connection (HTTPS)'));
    await tester.pump();

    expect(isSecure(tester), isTrue);
  });

  testWidgets('does not save without a host', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await openDialog(tester);

    await tester.tap(find.text('Save'));
    await settle(tester);

    expect(find.text('Server host cannot be empty.'), findsOneWidget);
  });

  testWidgets('saves the address it could reach', (tester) async {
    final overrides = HttpOverrides.current;
    HttpOverrides.global = null;
    addTearDown(() => HttpOverrides.global = overrides);
    SharedPreferences.setMockInitialValues({});
    if (!locator.isRegistered<DioClient>()) {
      locator.registerSingleton<DioClient>(
        DioClient.local(baseUrl: 'http://unused/'),
      );
    }
    addTearDown(locator.unregister<DioClient>);
    final server = (await tester.runAsync(
      () => HttpServer.bind(InternetAddress.loopbackIPv4, 0),
    ))!;
    final port = server.port;
    server.listen((request) {
      request.response.statusCode = 404;
      request.response.close();
    });
    await openDialog(tester);

    await tester.enterText(
      find.byType(TextField),
      '127.0.0.1:$port/csAdmin',
    );
    await tester.pump();
    await tester.tap(find.text('Save'));
    await settle(tester);

    expect(find.text('Server Host & Port'), findsNothing);
    final baseUrl = await tester.runAsync(ServerConfig.getBaseUrl);
    await tester.runAsync(() => server.close(force: true));
    expect(baseUrl, 'http://127.0.0.1:$port/csAdmin/');

    // Lets the 3 second connection timeout of the check run out.
    await tester.pump(const Duration(seconds: 4));
  });
}
