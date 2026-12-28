import 'dart:io';

import 'package:el_csadmin/app_config/app_config.dart';
import 'package:el_csadmin/app_config/configs/rendezvous_config.dart';
import 'package:el_csadmin/core/network/server_config.dart';
import 'package:el_csadmin/data/remote/dio_client.dart';
import 'package:el_csadmin/injector.dart';
import 'package:el_csadmin/shared/widgets/server_config_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestBrandWithServers extends BrandConfig {
  _TestBrandWithServers(this._servers);

  final List<BrandServerPreset> _servers;

  @override
  String get brandId => 'test_dialog_servers';

  @override
  String get securitiesCode => 'TD';

  @override
  String get securitiesName => 'Test Dialog';

  @override
  String get bundleId => 'com.test.dialog';

  @override
  String get innoSetupAppId => '{{33333333-3333-3333-3333-333333333333}';

  @override
  List<BrandServerPreset> get defaultServers => _servers;
}

void main() {
  setUp(() => AppConfig.overrideConfig = RendezvousConfig());
  tearDown(() => AppConfig.overrideConfig = null);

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

  group('with AppConfig defaultServers dropdown', () {
    tearDown(() => AppConfig.overrideConfig = null);

    testWidgets(
      'shows dropdown, hides manual fields for preset, shows them for Custom',
      (tester) async {
        AppConfig.overrideConfig = _TestBrandWithServers(const [
          BrandServerPreset(
            id: 'primary',
            name: 'Production',
            address: 'cs.example.com:29001/csAdmin',
            isSecure: true,
            isDefault: true,
          ),
          BrandServerPreset(
            id: 'uat',
            name: 'UAT',
            address: '192.168.10.20:8080/csAdmin',
          ),
        ]);
        SharedPreferences.setMockInitialValues({});
        await openDialog(tester);

        expect(
          find.byKey(const ValueKey('server-config-dropdown')),
          findsOneWidget,
        );
        expect(find.text('Production'), findsOneWidget);
        expect(find.byType(TextField), findsNothing);
        expect(find.byType(Checkbox), findsNothing);

        // Switch dropdown to Custom -> manual fields appear.
        await tester.tap(find.byKey(const ValueKey('server-config-dropdown')));
        await settle(tester);
        await tester.tap(find.text('Custom').last);
        await settle(tester);

        expect(find.byType(TextField), findsOneWidget);
        expect(find.byType(Checkbox), findsOneWidget);
        expect(find.text('Server Host & Port'), findsOneWidget);
      },
    );

    testWidgets('saves selected preset from dropdown', (tester) async {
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

      AppConfig.overrideConfig = _TestBrandWithServers([
        const BrandServerPreset(
          id: 'primary',
          name: 'Production',
          address: 'cs.example.com:29001/csAdmin',
          isSecure: true,
          isDefault: true,
        ),
        BrandServerPreset(
          id: 'local',
          name: 'Local UAT',
          address: '127.0.0.1:$port/csAdmin',
          isSecure: false,
          appcastUrl: 'http://127.0.0.1:$port/custom/appcast.xml',
        ),
      ]);

      await openDialog(tester);

      await tester.tap(find.byKey(const ValueKey('server-config-dropdown')));
      await settle(tester);
      await tester.tap(find.text('Local UAT').last);
      await settle(tester);

      await tester.tap(find.text('Save'));
      await settle(tester);

      expect(find.text('Server Configuration'), findsNothing);
      final presetId = await tester.runAsync(ServerConfig.getSelectedPresetId);
      final baseUrl = await tester.runAsync(ServerConfig.getBaseUrl);
      final appcastUri = await tester.runAsync(ServerConfig.getAppcastUri);
      await tester.runAsync(() => server.close(force: true));

      expect(presetId, 'local');
      expect(baseUrl, 'http://127.0.0.1:$port/csAdmin/');
      expect(appcastUri, Uri.parse('http://127.0.0.1:$port/custom/appcast.xml'));

      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets(
      'fits 800x460 login window without overflow in Custom mode with error',
      (tester) async {
        AppConfig.overrideConfig = _TestBrandWithServers(const [
          BrandServerPreset(
            id: 'primary',
            name: 'Production',
            address: 'cs.example.com:29001/csAdmin',
            isSecure: true,
            isDefault: true,
          ),
        ]);
        SharedPreferences.setMockInitialValues({'server_host': '127.0.0.1'});

        tester.view.physicalSize = const Size(800, 460);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(0.55)),
            child: MaterialApp(
              home: Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () =>
                        ServerConfigDialog.show(context, isDismissible: true),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await settle(tester);

        // Clear host and tap Save to also display the status error line.
        await tester.enterText(find.byType(TextField), '');
        await tester.tap(find.text('Save'));
        await settle(tester);

        expect(find.text('Server host cannot be empty.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
