import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:el_csadmin/features/updater/domain/repositories/update_preferences.dart';
import 'package:el_csadmin/features/updater/domain/services/update_installer.dart';
import 'package:el_csadmin/features/updater/presentation/bloc/update_cubit.dart';

import 'updater_fakes.dart';

void main() {
  late Harness h;

  tearDown(() async => h.dispose());

  test('unsupported without feed or installer', () async {
    h = Harness();
    final cubit = UpdateCubit(
      feed: null,
      client: FakeClient(),
      preferences: FakePreferences(),
      installer: FakeInstaller(),
      currentVersion: h.cubit.state.current,
      quitApp: () async {},
    );
    expect(cubit.state.status, UpdateStatus.unsupported);
    expect(await cubit.allowsStart(), isTrue);
    await cubit.close();
  });

  test('login schedules the first check after the initial delay', () async {
    h = Harness(releases: [release('1.1.0+2')]);
    expect(h.client.calls, 0);
    h.login.add(true);
    await Future<void>.delayed(const Duration(milliseconds: 5));
    expect(h.client.calls, 0, reason: 'initial delay not over yet');
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(h.client.calls, 1);
    expect(h.cubit.state.hasUpdate, isTrue);
    expect(h.cubit.state.showPrompt, isTrue);
  });

  test('logout cancels the timer and hides the prompt', () async {
    h = Harness(releases: [release('1.1.0+2')]);
    await h.cubit.check();
    expect(h.cubit.state.prompt, isTrue);
    h.login.add(true);
    h.login.add(false);
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(h.cubit.state.prompt, isFalse);
    expect(h.client.calls, 1, reason: 'no scheduled check after logout');
  });

  test('up to date + user check notifies and cleans old downloads', () async {
    h = Harness(releases: [release('1.0.0+1'), release('0.9.0+1')]);
    final notices = <UpdateNotice>[];
    h.cubit.notices.listen(notices.add);
    await h.cubit.check(userInitiated: true);
    await h.settle();
    expect(h.cubit.state.status, UpdateStatus.upToDate);
    expect(h.cubit.state.history.length, 2);
    expect(notices, [UpdateNotice.upToDate]);
    expect(h.installer.cleanups, 1);
  });

  test('refresh is silent', () async {
    h = Harness(releases: [release('1.1.0+2')]);
    final notices = <UpdateNotice>[];
    h.cubit.notices.listen(notices.add);
    await h.cubit.refresh();
    await h.settle();
    expect(notices, isEmpty);
    expect(
      h.installer.downloads,
      isEmpty,
      reason: 'user checks never auto-download',
    );
  });

  test('failed check keeps an earlier available status, else failed', () async {
    h = Harness(releases: [release('1.1.0+2')]);
    final notices = <UpdateNotice>[];
    h.cubit.notices.listen(notices.add);
    h.client.error = Exception('down');
    await h.cubit.check(userInitiated: true);
    await h.settle();
    expect(h.cubit.state.status, UpdateStatus.failed);
    expect(notices, [UpdateNotice.checkFailed]);

    h.client.error = null;
    await h.cubit.refresh();
    expect(h.cubit.state.status, UpdateStatus.available);
    h.client.error = Exception('down');
    await h.cubit.refresh();
    expect(h.cubit.state.status, UpdateStatus.available);
  });

  test('scheduled check after login downloads in the background', () async {
    h = Harness(releases: [release('1.1.0+2')]);
    h.login.add(true);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(h.installer.downloads.single.version.full, '1.1.0+2');
    expect(h.cubit.state.status, UpdateStatus.ready);
    expect(h.cubit.state.showPrompt, isTrue);
  });

  test('skip hides the release; critical ignores the stored skip', () async {
    h = Harness(releases: [release('1.1.0+2')]);
    await h.cubit.refresh();
    await h.cubit.skipRelease();
    expect(h.preferences.skipped, '1.1.0+2');
    expect(h.cubit.state.showPrompt, isFalse);
    expect(h.cubit.state.showIndicator, isFalse);

    await h.cubit.refresh();
    expect(h.cubit.state.skipped, isTrue);
    expect(h.cubit.state.prompt, isFalse);

    h.client.items = [release('1.1.0+2', critical: true)];
    await h.cubit.refresh();
    expect(h.cubit.state.critical, isTrue);
    expect(h.cubit.state.skipped, isFalse);
    expect(h.cubit.state.showPrompt, isTrue);
    await h.cubit.skipRelease();
    expect(
      h.cubit.state.skipped,
      isFalse,
      reason: 'critical cannot be skipped',
    );
  });

  test('remind later hides the prompt until remindAfter passes', () async {
    h = Harness(releases: [release('1.1.0+2')]);
    await h.cubit.refresh();
    await h.cubit.remindLater();
    expect(h.preferences.storedReminder!.version, '1.1.0+2');
    await h.cubit.refresh();
    expect(h.cubit.state.prompt, isFalse);
    h.now = h.now.add(const Duration(hours: 25));
    await h.cubit.refresh();
    expect(h.cubit.state.prompt, isTrue);
  });

  test(
    'stored reminder for an older version does not hide a new one',
    () async {
      h = Harness(releases: [release('1.2.0+3')]);
      h.preferences.storedReminder = UpdateReminder('1.1.0+2', h.now);
      await h.cubit.refresh();
      expect(h.cubit.state.prompt, isTrue);
    },
  );

  test('forced release in the middle still locks the app', () async {
    // 1.0 is locked: 1.1 is forced for every older version, 1.2 is normal.
    h = Harness(
      current: '1.0.0+1',
      releases: [release('1.2.0+3'), release('1.1.0+2', forced: true)],
    );
    await h.cubit.refresh();
    expect(h.cubit.state.release!.version.full, '1.2.0+3');
    expect(h.cubit.state.forced, isTrue);
    expect(h.cubit.state.critical, isTrue);
    expect(h.cubit.state.blocksApp, isTrue);
    expect(h.cubit.state.showPrompt, isFalse, reason: 'the gate shows instead');
  });

  test('forced-below bound only locks older versions', () async {
    h = Harness(
      current: '1.1.5+4',
      releases: [release('1.2.0+5', forced: true, forcedBelow: '1.1.0')],
    );
    await h.cubit.refresh();
    expect(h.cubit.state.forced, isFalse);
    expect(h.cubit.state.blocksApp, isFalse);
  });

  group('allowsStart (splash, like OLT allowsConnection)', () {
    test('up to date or normal update opens Login', () async {
      h = Harness(releases: [release('1.1.0+2')]);
      expect(await h.cubit.allowsStart(), isTrue);
      expect(h.client.feeds.single, feedUrl);
      await h.settle();
      expect(h.installer.downloads, isEmpty, reason: 'not logged in');
    });

    test('a required update blocks and downloads before login', () async {
      h = Harness(releases: [release('1.1.0+2', forced: true)]);
      expect(await h.cubit.allowsStart(), isFalse);
      await h.settle();
      expect(h.installer.downloads, hasLength(1));
      expect(h.cubit.state.status, UpdateStatus.ready);
      expect(await h.cubit.allowsStart(), isFalse);
    });

    test('server down or 404 opens Login (fails open)', () async {
      h = Harness(releases: [release('1.1.0+2', forced: true)]);
      h.client.error = Exception('server down');
      expect(await h.cubit.allowsStart(), isTrue);
    });

    test('a slow server opens Login after the timeout', () async {
      h = Harness(releases: [release('1.1.0+2', forced: true)]);
      h.client.gate = Completer<void>();
      expect(
        await h.cubit.allowsStart(timeout: const Duration(milliseconds: 20)),
        isTrue,
        reason: 'a slow update server must not lock the user out',
      );
      h.client.gate!.complete();
      await h.settle();
      expect(h.cubit.state.blocksApp, isTrue, reason: 'applies once known');
    });

    test('waits for a running check instead of starting another', () async {
      h = Harness(releases: [release('1.1.0+2', forced: true)]);
      h.client.gate = Completer<void>();
      final running = h.cubit.refresh();
      final allowed = h.cubit.allowsStart();
      h.client.gate!.complete();
      await running;
      expect(await allowed, isFalse);
      expect(h.client.calls, 1);
    });

    test('a known result is not checked again', () async {
      h = Harness(releases: []);
      await h.cubit.refresh();
      expect(await h.cubit.allowsStart(), isTrue);
      expect(h.client.calls, 1);
    });

    test('off in this build opens Login', () async {
      h = Harness();
      final cubit = UpdateCubit(
        feed: null,
        client: FakeClient(),
        preferences: FakePreferences(),
        installer: FakeInstaller(),
        currentVersion: h.cubit.state.current,
        quitApp: () async {},
      );
      expect(await cubit.allowsStart(), isTrue);
      await cubit.close();
    });
  });

  test('download failure notifies and returns to available', () async {
    h = Harness(releases: [release('1.1.0+2')]);
    final notices = <UpdateNotice>[];
    h.cubit.notices.listen(notices.add);
    h.installer.downloadError = const UpdateInstallException(
      UpdateFailureKind.verify,
      'bad signature',
    );
    await h.cubit.refresh();
    await h.cubit.install();
    await h.settle();
    expect(h.cubit.state.status, UpdateStatus.available);
    expect(notices, [UpdateNotice.verifyFailed]);

    h.installer.downloadError = const UpdateInstallException(
      UpdateFailureKind.download,
      'size',
    );
    await h.cubit.install();
    await h.settle();
    expect(notices.last, UpdateNotice.downloadFailed);
  });

  test('cancel download goes back to available', () async {
    h = Harness(releases: [release('1.1.0+2')]);
    await h.cubit.refresh();
    h.installer.downloadGate = Completer<String>();
    final future = h.cubit.install();
    await h.settle();
    expect(h.cubit.state.status, UpdateStatus.downloading);
    expect(h.cubit.state.progress, 0.5);
    h.cubit.cancelDownload();
    await future;
    expect(h.cubit.state.status, UpdateStatus.available);
  });

  test('restart to update launches the helper and quits', () async {
    h = Harness(releases: [release('1.1.0+2')]);
    await h.cubit.refresh();
    await h.cubit.install();
    expect(h.cubit.state.status, UpdateStatus.ready);
    await h.cubit.install();
    expect(h.installer.launched.single, endsWith('1.1.0+2.zip'));
    expect(h.quits, 1);
  });

  test('restart failure keeps ready and notifies, app stays open', () async {
    h = Harness(releases: [release('1.1.0+2')]);
    final notices = <UpdateNotice>[];
    h.cubit.notices.listen(notices.add);
    await h.cubit.refresh();
    await h.cubit.install();
    h.installer.launchError = Exception('relay failed');
    await h.cubit.restartToUpdate();
    await h.settle();
    expect(h.cubit.state.status, UpdateStatus.ready);
    expect(h.quits, 0);
    expect(notices, [UpdateNotice.installFailed]);
  });

  test('details open/close and hidePrompt', () async {
    h = Harness(releases: [release('1.1.0+2')]);
    await h.cubit.refresh();
    h.cubit.detailsOpened();
    expect(h.cubit.state.showPrompt, isFalse);
    h.cubit.detailsClosed();
    expect(h.cubit.state.showPrompt, isTrue);
    h.cubit.hidePrompt();
    expect(h.cubit.state.showPrompt, isFalse);
    expect(h.preferences.storedReminder, isNull);
  });

  group('changeFeed (server switch)', () {
    test('unlocks when the new server has no forced update', () async {
      h = Harness(releases: [release('1.1.0+2', forced: true)]);
      expect(await h.cubit.allowsStart(), isFalse);
      expect(h.cubit.state.blocksApp, isTrue);

      final otherFeed = Uri.parse(
        'http://192.168.1.20:8080/appcast/cs-admin/appcast.xml',
      );
      h.client.items = [release('1.0.0+1')];
      expect(await h.cubit.changeFeed(otherFeed), UpdateCheckResult.done);
      expect(h.client.feeds.last, otherFeed);
      expect(h.cubit.state.blocksApp, isFalse);
      expect(h.cubit.state.status, UpdateStatus.upToDate);
    });

    test('fails open and unlocks when the new server has no appcast', () async {
      h = Harness(releases: [release('1.1.0+2', forced: true)]);
      expect(await h.cubit.allowsStart(), isFalse);
      expect(h.cubit.state.blocksApp, isTrue);

      final otherFeed = Uri.parse(
        'http://192.168.1.21:8080/appcast/cs-admin/appcast.xml',
      );
      h.client.error = Exception('404 not found');
      expect(await h.cubit.changeFeed(otherFeed), UpdateCheckResult.failed);
      expect(h.client.feeds.last, otherFeed);
      expect(h.cubit.state.blocksApp, isFalse);
      expect(h.cubit.state.release, isNull);
      expect(h.cubit.state.status, UpdateStatus.failed);
    });

    test('stays locked with the new release when new server also forces', () async {
      h = Harness(releases: [release('1.1.0+2', forced: true)]);
      expect(await h.cubit.allowsStart(), isFalse);

      final otherFeed = Uri.parse(
        'http://192.168.1.22:8080/appcast/cs-admin/appcast.xml',
      );
      h.client.items = [release('1.2.0+3', forced: true, notes: 'Server B')];
      expect(await h.cubit.changeFeed(otherFeed), UpdateCheckResult.done);
      expect(h.client.feeds.last, otherFeed);
      expect(h.cubit.state.blocksApp, isTrue);
      expect(h.cubit.state.release?.version.full, '1.2.0+3');
    });
  });
}
