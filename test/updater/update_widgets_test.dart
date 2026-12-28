import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:el_csadmin/core/theme/theme.dart';
import 'package:el_csadmin/features/updater/presentation/bloc/update_cubit.dart';
import 'package:el_csadmin/features/updater/presentation/widgets/update_ui.dart';
import 'package:el_csadmin/features/updater/presentation/pages/updates_page.dart';
import 'package:el_csadmin/features/updater/presentation/widgets/update_details_dialog.dart';
import 'package:el_csadmin/features/updater/presentation/widgets/update_force_gate.dart';
import 'package:el_csadmin/features/updater/presentation/widgets/update_login_notice.dart';
import 'package:el_csadmin/features/updater/presentation/widgets/update_prompt_card.dart';

import 'updater_fakes.dart';

Future<Harness> _pump(
  WidgetTester tester,
  Widget Function(BuildContext context) home, {
  List<dynamic> releases = const [],
  String current = '1.0.0+1',
  bool gate = false,
  Future<bool?> Function(BuildContext context)? onChangeServer,
  Future<Uri?> Function()? resolveFeedUri,
}) async {
  tester.view.physicalSize = const Size(1400, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final h = Harness(releases: releases.cast(), current: current);
  await tester.pumpWidget(
    BlocProvider.value(
      value: h.cubit,
      child: MaterialApp(
        theme: lightTheme(),
        builder: gate
            ? (context, child) => UpdateForceGate(
                onQuit: () async => h.quits++,
                onChangeServer: onChangeServer,
                resolveFeedUri: resolveFeedUri,
                child: child!,
              )
            : null,
        home: Builder(builder: (context) => Scaffold(body: home(context))),
      ),
    ),
  );
  // Dispose the tree before the cubit (a listening widget can make close()
  // hang).
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox());
    await h.dispose();
  });
  return h;
}

void main() {
  testWidgets('login notice like OLT: shows a newer version, opens details', (
    tester,
  ) async {
    final h = await _pump(
      tester,
      (_) => const UpdateLoginNotice(),
      releases: [release('1.1.0+2')],
    );
    expect(find.byKey(const ValueKey('update-login-notice')), findsNothing);

    await h.cubit.allowsStart();
    await tester.pumpAndSettle();
    expect(
      find.text(UpdateTexts.loginNoticeAvailable('1.1.0')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const ValueKey('update-login-notice')));
    await tester.pumpAndSettle();
    expect(find.text(UpdateTexts.detailsTitle('1.1.0')), findsOneWidget);
  });

  testWidgets('login notice hides for a skipped or required update', (
    tester,
  ) async {
    final h = await _pump(
      tester,
      (_) => const UpdateLoginNotice(),
      releases: [release('1.1.0+2', forced: true)],
    );
    await h.cubit.allowsStart();
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('update-login-notice')),
      findsNothing,
      reason: 'the Update required screen covers the app instead',
    );
  });
  testWidgets('prompt card shows, opens details, hides after 45 s', (
    tester,
  ) async {
    final h = await _pump(
      tester,
      (_) => const Stack(children: [UpdatePromptCard()]),
      releases: [release('1.1.0+2')],
    );
    await h.cubit.refresh();
    await tester.pump();
    expect(find.byKey(const ValueKey('update-prompt-card')), findsOneWidget);
    expect(find.text(UpdateTexts.promptAvailable), findsOneWidget);

    await tester.tap(find.text(UpdateTexts.details));
    await tester.pumpAndSettle();
    expect(find.byType(UpdateDetailsDialog), findsOneWidget);
    expect(
      find.byKey(const ValueKey('update-prompt-card')),
      findsNothing,
      reason: 'no double prompt while the dialog is open',
    );

    await tester.tap(find.text(UpdateTexts.later));
    await tester.pumpAndSettle();
    expect(find.byType(UpdateDetailsDialog), findsNothing);
    expect(h.preferences.storedReminder?.version, '1.1.0+2');
    expect(find.byKey(const ValueKey('update-prompt-card')), findsNothing);

    h.now = h.now.add(const Duration(days: 2));
    await h.cubit.refresh();
    await tester.pump();
    expect(find.byKey(const ValueKey('update-prompt-card')), findsOneWidget);
    await tester.pump(const Duration(seconds: 46));
    expect(find.byKey(const ValueKey('update-prompt-card')), findsNothing);
  });

  testWidgets('critical prompt stays and cannot be skipped', (tester) async {
    final h = await _pump(
      tester,
      (_) => const Stack(children: [UpdatePromptCard()]),
      releases: [release('1.1.0+2', critical: true)],
    );
    await h.cubit.refresh();
    await tester.pump();
    expect(find.text(UpdateTexts.promptCritical), findsOneWidget);
    await tester.pump(const Duration(seconds: 60));
    expect(find.byKey(const ValueKey('update-prompt-card')), findsOneWidget);

    await tester.tap(find.text(UpdateTexts.details));
    await tester.pumpAndSettle();
    expect(find.text(UpdateTexts.skip), findsNothing);
    expect(find.text(UpdateTexts.hintCritical), findsOneWidget);
  });

  testWidgets('details dialog: skip and update now', (tester) async {
    final h = await _pump(
      tester,
      (context) => TextButton(
        onPressed: () => showUpdateDetailsDialog(context),
        child: const Text('open'),
      ),
      releases: [release('1.1.0+2', notes: 'Line one')],
    );
    await h.cubit.refresh();
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Line one'), findsOneWidget);
    expect(find.text(UpdateTexts.detailsTitle('1.1.0')), findsOneWidget);

    await tester.tap(find.text(UpdateTexts.updateNow));
    await tester.pumpAndSettle();
    expect(h.installer.downloads, hasLength(1));
    expect(
      find.text(UpdateTexts.restart),
      findsOneWidget,
      reason: 'ready: Later / Restart',
    );
    await tester.tap(find.text(UpdateTexts.restart));
    await tester.pumpAndSettle();
    expect(h.installer.launched, hasLength(1));
    expect(h.quits, 1);
  });

  testWidgets('updates page: status, check button and history', (tester) async {
    final h = await _pump(
      tester,
      (_) => const UpdatesPage(),
      current: '1.1.0+2',
      releases: [
        release('1.2.0+3', notes: 'Newest notes'),
        release('1.1.0+2', notes: 'Installed notes', critical: true),
      ],
    );
    await tester.pumpAndSettle();
    expect(h.client.calls, 1, reason: 'opening the page refreshes');
    expect(find.text('Version 1.2.0 is available'), findsOneWidget);
    expect(find.text(UpdateTexts.tagLatest), findsOneWidget);
    expect(find.text(UpdateTexts.tagInstalled), findsOneWidget);
    expect(find.text(UpdateTexts.tagCritical), findsOneWidget);
    expect(find.text('Newest notes'), findsOneWidget, reason: 'top expanded');
    expect(find.text('Installed notes'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Newest notes')).dx,
      moreOrLessEquals(tester.getTopLeft(find.text('1.2.0')).dx, epsilon: 1),
      reason: 'notes are left-aligned with the version, not centered',
    );

    h.client.items = [release('1.1.0+2')];
    await tester.tap(find.byKey(const ValueKey('update-check-button')));
    await tester.pumpAndSettle();
    expect(h.client.calls, 2);
    expect(find.text('You are using the latest version'), findsOneWidget);
  });

  testWidgets('updates page shows only the 5 newest releases', (tester) async {
    await _pump(
      tester,
      (_) => const UpdatesPage(),
      current: '1.0.7+7',
      releases: [for (var i = 7; i >= 1; i--) release('1.0.$i+$i')],
    );
    await tester.pumpAndSettle();
    for (var i = 7; i >= 3; i--) {
      expect(find.text('1.0.$i'), findsWidgets);
    }
    expect(find.text('1.0.2'), findsNothing);
    expect(find.text('1.0.1'), findsNothing);
  });

  testWidgets('force gate locks the app and shows inline errors', (
    tester,
  ) async {
    var taps = 0;
    final h = await _pump(
      tester,
      (_) => Center(
        child: ElevatedButton(
          onPressed: () => taps++,
          child: const Text('app'),
        ),
      ),
      releases: [release('1.1.0+2', forced: true, notes: 'Must update')],
      gate: true,
    );
    await tester.tap(find.text('app'));
    expect(taps, 1);

    h.installer.downloadGate = null;
    h.installer.downloadError = Exception('network');
    expect(await h.cubit.allowsStart(), isFalse);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('update-force-gate')), findsOneWidget);
    expect(find.text('Must update'), findsOneWidget);
    expect(
      find.text(UpdateTexts.notice(UpdateNotice.downloadFailed)),
      findsOneWidget,
    );
    expect(find.text(UpdateTexts.retry), findsOneWidget);
    final manual = find.byKey(const ValueKey('update-force-gate-manual'));
    expect(manual, findsOneWidget, reason: 'like OLT: shown after a failure');

    await tester.tap(find.text('app'), warnIfMissed: false);
    expect(taps, 1, reason: 'clicks do not reach the app');

    h.installer.downloadError = null;
    final gate = h.installer.downloadGate = Completer<String>();
    await tester.tap(find.text(UpdateTexts.retry));
    await tester.pump();
    expect(manual, findsNothing, reason: 'hidden while downloading');

    gate.complete('C:/tmp/1.1.0+2.zip');
    await tester.pumpAndSettle();
    expect(find.text(UpdateTexts.restart), findsOneWidget);
    expect(manual, findsNothing, reason: 'no failure, no manual route');
    await tester.tap(find.text(UpdateTexts.closeApp));
    expect(h.quits, 1);
  });

  testWidgets('force gate allows changing server and unlocks on new server', (
    tester,
  ) async {
    var taps = 0;
    final newFeed = Uri.parse(
      'http://192.168.1.99:8080/appcast/cs-admin/appcast.xml',
    );
    final h = await _pump(
      tester,
      (_) => Center(
        child: ElevatedButton(
          onPressed: () => taps++,
          child: const Text('app'),
        ),
      ),
      releases: [release('1.1.0+2', forced: true, notes: 'Must update')],
      gate: true,
      onChangeServer: (context) => showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Server Configuration'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Save Server'),
            ),
          ],
        ),
      ),
      resolveFeedUri: () async => newFeed,
    );

    expect(await h.cubit.allowsStart(), isFalse);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('update-force-gate')), findsOneWidget);

    final changeServerBtn = find.byKey(
      const ValueKey('update-force-gate-change-server'),
    );
    expect(changeServerBtn, findsOneWidget);

    h.client.items = [release('1.0.0+1')];
    await tester.tap(changeServerBtn);
    await tester.pumpAndSettle();
    expect(find.text('Server Configuration'), findsOneWidget);

    await tester.tap(find.text('Save Server'));
    await tester.pumpAndSettle();

    expect(h.client.feeds.last, newFeed);
    expect(find.byKey(const ValueKey('update-force-gate')), findsNothing);

    await tester.tap(find.text('app'));
    expect(taps, 1, reason: 'app is interactive again after server switch');
  });
}
