import 'dart:async';

import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:el_csadmin/features/updater/domain/entities/app_version.dart';
import 'package:el_csadmin/features/updater/domain/entities/appcast_release.dart';
import 'package:el_csadmin/features/updater/domain/repositories/appcast_client.dart';
import 'package:el_csadmin/features/updater/domain/repositories/update_preferences.dart';
import 'package:el_csadmin/features/updater/domain/services/update_installer.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'update_state.dart';
export 'update_state.dart';

/// Checks appcast.xml on a schedule, downloads update packages in the
/// background, and decides whether the splash may open Login (a required
/// update blocks it). Works like the OLT app's AppUpdateCubit.
///
/// [feed] is APPCAST_URL from the build config; null turns auto update off.
class UpdateCubit extends Cubit<UpdateState> {
  Uri? _feed;
  final Uri? _fallbackFeed;
  final AppcastClient _client;
  final UpdatePreferences _preferences;
  final UpdateInstaller? _installer;
  final Future<void> Function() _quitApp;
  final DateTime Function() _now;
  final Duration initialDelay;
  final Duration checkInterval;
  final Duration remindAfter;
  final Duration progressThrottle;

  /// How long the splash waits for the first check (OLT: 5 seconds).
  static const startupCheckTimeout = Duration(seconds: 5);

  final _notices = StreamController<UpdateNotice>.broadcast();
  Timer? _timer;
  Future<UpdateCheckResult>? _checking;
  Future<void>? _downloading;
  AppVersion? _downloadingVersion;
  String? _readyFile;
  AppVersion? _readyVersion;
  bool _loggedIn = false;
  bool _reminded = false;
  int _feedGeneration = 0;
  final Stopwatch _progressClock = Stopwatch();

  UpdateCubit({
    required Uri? feed,
    Uri? fallbackFeed,
    required AppcastClient client,
    required UpdatePreferences preferences,
    required UpdateInstaller? installer,
    required AppVersion currentVersion,
    required Future<void> Function() quitApp,
    DateTime Function()? now,
    this.initialDelay = const Duration(seconds: 120),
    this.checkInterval = const Duration(minutes: 60),
    this.remindAfter = const Duration(hours: 24),
    this.progressThrottle = const Duration(milliseconds: 150),
  }) : _feed = feed,
       _fallbackFeed = fallbackFeed ?? feed,
       _client = client,
       _preferences = preferences,
       _installer = installer,
       _quitApp = quitApp,
       _now = now ?? DateTime.now,
       super(
         UpdateState(
           status: (feed != null && installer != null)
               ? UpdateStatus.idle
               : UpdateStatus.unsupported,
           current: currentVersion,
         ),
       );

  bool get isSupported => _feed != null && _installer != null;

  Uri? get currentFeed => _feed;

  Stream<UpdateNotice> get notices => _notices.stream;

  // ------------------------------------------------------------ schedule

  /// Called by the main layout: checks start [initialDelay] after login and
  /// repeat every [checkInterval] while logged in.
  void loggedInChanged(bool loggedIn) {
    if (!isSupported || isClosed || loggedIn == _loggedIn) return;
    _loggedIn = loggedIn;
    _timer?.cancel();
    _timer = null;
    if (loggedIn) {
      _timer = Timer(initialDelay, () {
        unawaited(check());
        _timer = Timer.periodic(checkInterval, (_) => unawaited(check()));
      });
    } else if (state.prompt) {
      emit(state.copyWith(prompt: false));
    }
  }

  // --------------------------------------------------------------- check

  /// Checks the feed. With [userInitiated] the result is announced through
  /// [notices] and nothing is downloaded automatically.
  Future<void> check({bool userInitiated = false}) =>
      _runCheck(userInitiated: userInitiated, notify: userInitiated);

  /// Same as a user check but silent (used by the updates dialog).
  Future<void> refresh() => _runCheck(userInitiated: true, notify: false);

  Future<UpdateCheckResult> _runCheck({
    required bool userInitiated,
    required bool notify,
    bool resetOnFailure = false,
  }) async {
    if (!isSupported || isClosed) return UpdateCheckResult.disabled;
    final running = _checking;
    if (running != null) {
      final result = await running;
      if (notify) _announceCheck(result);
      return result;
    }
    final future = _check(
      userInitiated: userInitiated,
      resetOnFailure: resetOnFailure,
    );
    _checking = future;
    try {
      final result = await future;
      if (notify) _announceCheck(result);
      return result;
    } finally {
      if (identical(_checking, future)) _checking = null;
    }
  }

  /// Switches the appcast feed (e.g. after the user changes server) and
  /// re-checks against the new server. Fails open on error or timeout so a
  /// server without appcast.xml unlocks the app.
  Future<UpdateCheckResult> changeFeed(
    Uri? feed, {
    Duration timeout = startupCheckTimeout,
  }) async {
    if (_installer == null || isClosed) return UpdateCheckResult.disabled;
    final nextFeed = feed ?? _fallbackFeed;
    _feedGeneration++;
    _checking = null;
    if (_downloadingVersion != null) {
      _installer.cancelDownload();
    }
    _downloading = null;
    _downloadingVersion = null;
    _readyFile = null;
    _readyVersion = null;
    _reminded = false;
    _feed = nextFeed;

    if (nextFeed == null) {
      emit(
        state.copyWith(
          status: UpdateStatus.unsupported,
          release: null,
          history: const [],
          critical: false,
          forced: false,
          skipped: false,
          prompt: false,
          received: 0,
          total: 0,
          checkedAt: null,
        ),
      );
      return UpdateCheckResult.disabled;
    }

    final generation = _feedGeneration;
    final future = _runCheck(
      userInitiated: false,
      notify: false,
      resetOnFailure: true,
    );
    try {
      return await future.timeout(timeout);
    } on TimeoutException {
      WLog.info(
        name: LogId.updater,
        description:
            'Update check after server change timed out after ${timeout.inSeconds}s, unlocking',
      );
      if (!isClosed && generation == _feedGeneration) {
        emit(
          state.copyWith(
            status: UpdateStatus.failed,
            release: null,
            history: const [],
            critical: false,
            forced: false,
            skipped: false,
            prompt: false,
            received: 0,
            total: 0,
            checkedAt: null,
          ),
        );
      }
      return UpdateCheckResult.failed;
    }
  }

  void _announceCheck(UpdateCheckResult result) {
    if (result != UpdateCheckResult.done) {
      return _notify(UpdateNotice.checkFailed);
    }
    _notify(state.hasUpdate ? UpdateNotice.showDetails : UpdateNotice.upToDate);
  }

  Future<UpdateCheckResult> _check({
    required bool userInitiated,
    bool resetOnFailure = false,
  }) async {
    final installer = _installer!;
    final feed = _feed!;
    final generation = _feedGeneration;
    final previous = state;
    if (resetOnFailure || !_isBusy(previous.status)) {
      emit(state.copyWith(status: UpdateStatus.checking));
    }
    try {
      final history = await _client.releases(feed, installer.platform);
      if (isClosed || generation != _feedGeneration) {
        return UpdateCheckResult.disabled;
      }
      final current = state.current;
      final newer = history.where((r) => r.version > current).toList();
      final latest = newer.isEmpty ? null : newer.first;
      final forced = newer.any((r) => r.isForcedFor(current));
      final critical = forced || newer.any((r) => r.isCriticalFor(current));

      var skipped = false;
      var reminded = false;
      if (latest != null && !critical) {
        skipped = await _preferences.skippedVersion() == latest.version.full;
        final reminder = await _preferences.reminder();
        reminded =
            reminder != null &&
            reminder.version == latest.version.full &&
            _now().difference(reminder.at) < remindAfter;
      }
      if (isClosed || generation != _feedGeneration) {
        return UpdateCheckResult.disabled;
      }
      _reminded = reminded;

      if (_downloadingVersion != null &&
          _downloadingVersion != latest?.version) {
        installer.cancelDownload();
      }

      final UpdateStatus status;
      if (latest == null) {
        status = UpdateStatus.upToDate;
      } else if (state.status == UpdateStatus.installing) {
        status = UpdateStatus.installing;
      } else if (_readyFile != null && _readyVersion == latest.version) {
        status = UpdateStatus.ready;
      } else if (_downloadingVersion == latest.version) {
        status = UpdateStatus.downloading;
      } else {
        status = UpdateStatus.available;
      }

      emit(
        state.copyWith(
          status: status,
          release: latest,
          history: history,
          critical: critical,
          forced: forced,
          skipped: skipped,
          prompt: latest != null && !forced && !skipped && !reminded,
          checkedAt: _now(),
          received: status == UpdateStatus.downloading ? null : 0,
          total: status == UpdateStatus.downloading
              ? null
              : (latest?.sizeInBytes ?? 0),
        ),
      );
      if (latest == null) {
        _readyFile = null;
        _readyVersion = null;
        unawaited(installer.cleanup());
      } else if (status == UpdateStatus.available &&
          !skipped &&
          (forced || (!userInitiated && _loggedIn))) {
        unawaited(_startDownload(latest));
      }
      return UpdateCheckResult.done;
    } catch (e) {
      WLog.error(
        name: LogId.updater,
        description: 'Update check failed ($feed): $e',
      );
      if (isClosed || generation != _feedGeneration) {
        return UpdateCheckResult.disabled;
      }
      if (resetOnFailure) {
        emit(
          state.copyWith(
            status: UpdateStatus.failed,
            release: null,
            history: const [],
            critical: false,
            forced: false,
            skipped: false,
            prompt: false,
            received: 0,
            total: 0,
            checkedAt: null,
          ),
        );
      } else {
        final keep =
            _isBusy(previous.status) || previous.status == UpdateStatus.available;
        emit(
          state.copyWith(status: keep ? previous.status : UpdateStatus.failed),
        );
      }
      return UpdateCheckResult.failed;
    }
  }

  static bool _isBusy(UpdateStatus status) =>
      status == UpdateStatus.downloading ||
      status == UpdateStatus.ready ||
      status == UpdateStatus.installing;

  // ------------------------------------------------------------ download

  Future<void> _startDownload(AppcastRelease release) {
    final running = _downloading;
    if (running != null) return running;
    _downloadingVersion = release.version;
    _progressClock
      ..reset()
      ..start();
    emit(
      state.copyWith(
        status: UpdateStatus.downloading,
        received: 0,
        total: release.sizeInBytes,
      ),
    );
    final future = _download(release);
    _downloading = future;
    return future;
  }

  Future<void> _download(AppcastRelease release) async {
    final generation = _feedGeneration;
    try {
      final file = await _installer!.download(
        release,
        onProgress: (received, total) => _onProgress(release, received, total),
      );
      if (isClosed ||
          generation != _feedGeneration ||
          state.release?.version != release.version) {
        return;
      }
      _readyFile = file;
      _readyVersion = release.version;
      WLog.info(
        name: LogId.updater,
        description: 'Update ${release.version} downloaded and verified',
      );
      emit(
        state.copyWith(
          status: UpdateStatus.ready,
          received: state.total > 0 ? state.total : state.received,
          prompt: !state.skipped && !_reminded,
        ),
      );
    } on UpdateCancelledException {
      if (!isClosed &&
          generation == _feedGeneration &&
          state.status == UpdateStatus.downloading) {
        emit(state.copyWith(status: UpdateStatus.available, received: 0));
      }
    } on UpdateInstallException catch (e) {
      WLog.error(name: LogId.updater, description: '$e');
      if (!isClosed && generation == _feedGeneration) {
        emit(state.copyWith(status: UpdateStatus.available, received: 0));
        _notify(
          e.kind == UpdateFailureKind.verify
              ? UpdateNotice.verifyFailed
              : UpdateNotice.downloadFailed,
        );
      }
    } catch (e) {
      WLog.error(name: LogId.updater, description: 'Download failed: $e');
      if (!isClosed && generation == _feedGeneration) {
        emit(state.copyWith(status: UpdateStatus.available, received: 0));
        _notify(UpdateNotice.downloadFailed);
      }
    } finally {
      if (generation == _feedGeneration) {
        _downloading = null;
        _downloadingVersion = null;
        _progressClock.stop();
      }
    }
  }

  void _onProgress(AppcastRelease release, int received, int total) {
    if (isClosed || state.status != UpdateStatus.downloading) return;
    final done = total > 0 && received >= total;
    if (!done && _progressClock.elapsed < progressThrottle) return;
    _progressClock
      ..reset()
      ..start();
    emit(
      state.copyWith(
        received: received,
        total: total > 0 ? total : release.sizeInBytes,
      ),
    );
  }

  // ------------------------------------------------------------- actions

  /// Restarts into the update when it is ready, otherwise starts
  /// downloading it.
  Future<void> install() async {
    final release = state.release;
    if (!isSupported || release == null) return;
    if (state.status == UpdateStatus.ready && _readyFile != null) {
      return restartToUpdate();
    }
    if (state.status == UpdateStatus.downloading ||
        state.status == UpdateStatus.installing) {
      return;
    }
    if (state.skipped) {
      await _preferences.saveSkippedVersion(null);
      if (!isClosed) emit(state.copyWith(skipped: false));
    }
    await _startDownload(release);
  }

  void cancelDownload() => _installer?.cancelDownload();

  /// Skips this version (not possible for important updates).
  Future<void> skipRelease() async {
    final release = state.release;
    if (release == null || state.critical) return;
    if (_downloadingVersion != null) _installer?.cancelDownload();
    await _preferences.saveSkippedVersion(release.version.full);
    if (!isClosed) emit(state.copyWith(skipped: true, prompt: false));
  }

  /// Hides the prompt for [remindAfter].
  Future<void> remindLater() async {
    final release = state.release;
    if (release == null) return;
    _reminded = true;
    if (!state.critical) {
      await _preferences.saveReminder(
        UpdateReminder(release.version.full, _now()),
      );
    }
    if (!isClosed) emit(state.copyWith(prompt: false));
  }

  /// Hides the prompt card until the next check, without saving anything.
  void hidePrompt() {
    if (state.prompt) emit(state.copyWith(prompt: false));
  }

  /// Starts the helper that installs the downloaded package, then quits.
  Future<void> restartToUpdate() async {
    final installer = _installer;
    final file = _readyFile;
    final release = state.release;
    if (installer == null || file == null || release == null) return;
    emit(state.copyWith(status: UpdateStatus.installing, prompt: false));
    try {
      await installer.launch(file, release);
    } catch (e) {
      WLog.error(name: LogId.updater, description: 'Update helper failed: $e');
      if (!isClosed) emit(state.copyWith(status: UpdateStatus.ready));
      _notify(UpdateNotice.installFailed);
      return;
    }
    await WLog.flush();
    await _quitApp();
  }

  void detailsOpened() {
    if (!state.detailsOpen) emit(state.copyWith(detailsOpen: true));
  }

  void detailsClosed() {
    if (state.detailsOpen) emit(state.copyWith(detailsOpen: false));
  }

  // ------------------------------------------------------------- startup

  /// The splash check, like `allowsConnection` in the OLT app: waits at most
  /// [timeout] for the first check, then says whether Login may open. Only a
  /// required update returns false (the "Update required" screen covers the
  /// app). Fails open: when the update server is down, slow or has no
  /// appcast.xml, Login opens so nobody is locked out by the update server.
  Future<bool> allowsStart({Duration timeout = startupCheckTimeout}) async {
    if (!isSupported || isClosed) return true;
    if (state.blocksApp) return false;
    if (state.checkedAt == null) {
      try {
        await (_checking ?? _runCheck(userInitiated: false, notify: false))
            .timeout(timeout);
      } on TimeoutException {
        WLog.info(
          name: LogId.updater,
          description:
              'Update check timed out after ${timeout.inSeconds}s, opening Login',
        );
        return true;
      }
    }
    return isClosed || !state.blocksApp;
  }

  void _notify(UpdateNotice notice) {
    if (!_notices.isClosed) _notices.add(notice);
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    if (_downloadingVersion != null) _installer?.cancelDownload();
    await _notices.close();
    return super.close();
  }
}
