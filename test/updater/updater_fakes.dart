import 'dart:async';

import 'package:el_csadmin/features/updater/domain/entities/app_version.dart';
import 'package:el_csadmin/features/updater/domain/entities/appcast_release.dart';
import 'package:el_csadmin/features/updater/domain/repositories/appcast_client.dart';
import 'package:el_csadmin/features/updater/domain/repositories/update_preferences.dart';
import 'package:el_csadmin/features/updater/domain/services/update_installer.dart';
import 'package:el_csadmin/features/updater/presentation/bloc/update_cubit.dart';

final feedUrl = Uri.parse('http://127.0.0.1:8090/cs-admin/appcast.xml');

AppcastRelease release(
  String version, {
  bool critical = false,
  String? criticalBelow,
  bool forced = false,
  String? forcedBelow,
  String notes = 'Notes',
  int size = 1000,
}) => AppcastRelease(
  version: AppVersion.parse(version),
  displayVersion: AppVersion.parse(version).shortLabel,
  downloadUrl: Uri.parse('http://127.0.0.1:8090/cs-admin/$version/a.zip'),
  title: 'Version $version',
  notes: notes,
  sizeInBytes: size,
  os: 'windows',
  isCritical: critical,
  criticalBelow: AppVersion.tryParse(criticalBelow),
  isForced: forced,
  forcedBelow: AppVersion.tryParse(forcedBelow),
  ecdsaSignature: 'sig',
  publishedAt: DateTime.utc(2026, 11, 13),
);

class FakeClient implements AppcastClient {
  List<AppcastRelease> items;
  Object? error;
  Completer<void>? gate;
  int calls = 0;
  final List<Uri> feeds = [];

  FakeClient([this.items = const []]);

  @override
  Future<List<AppcastRelease>> releases(Uri feed, String platform) async {
    calls++;
    feeds.add(feed);
    if (gate != null) await gate!.future;
    if (error != null) throw error!;
    return items;
  }
}

class FakePreferences implements UpdatePreferences {
  String? skipped;
  UpdateReminder? storedReminder;

  @override
  Future<UpdateReminder?> reminder() async => storedReminder;

  @override
  Future<void> saveReminder(UpdateReminder? reminder) async =>
      storedReminder = reminder;

  @override
  Future<void> saveSkippedVersion(String? version) async => skipped = version;

  @override
  Future<String?> skippedVersion() async => skipped;
}

class FakeInstaller implements UpdateInstaller {
  final List<AppcastRelease> downloads = [];
  final List<String> launched = [];
  Completer<String>? downloadGate;
  Object? downloadError;
  Object? launchError;
  int cancels = 0;
  int cleanups = 0;

  @override
  String get platform => 'windows';

  @override
  Future<String> download(
    AppcastRelease release, {
    void Function(int received, int total)? onProgress,
  }) async {
    downloads.add(release);
    onProgress?.call(release.sizeInBytes ~/ 2, release.sizeInBytes);
    if (downloadGate != null) return downloadGate!.future;
    if (downloadError != null) throw downloadError!;
    onProgress?.call(release.sizeInBytes, release.sizeInBytes);
    return 'C:/tmp/${release.version.full}.zip';
  }

  @override
  void cancelDownload() {
    cancels++;
    final gate = downloadGate;
    if (gate != null && !gate.isCompleted) {
      gate.completeError(const UpdateCancelledException());
    }
  }

  @override
  Future<void> launch(String file, AppcastRelease release) async {
    if (launchError != null) throw launchError!;
    launched.add(file);
  }

  @override
  Future<void> cleanup() async => cleanups++;
}

class Harness {
  final FakeClient client;
  final FakePreferences preferences = FakePreferences();
  final FakeInstaller installer;
  late final LoginSwitch login = LoginSwitch(() => cubit);
  int quits = 0;
  DateTime now = DateTime.utc(2026, 11, 13, 8);

  late final UpdateCubit cubit;

  Harness({
    List<AppcastRelease> releases = const [],
    String current = '1.0.0+1',
    Duration initialDelay = const Duration(milliseconds: 20),
    Duration checkInterval = const Duration(hours: 6),
  }) : client = FakeClient(releases),
       installer = FakeInstaller() {
    cubit = UpdateCubit(
      feed: feedUrl,
      client: client,
      preferences: preferences,
      installer: installer,
      currentVersion: AppVersion.parse(current),
      quitApp: () async => quits++,
      now: () => now,
      initialDelay: initialDelay,
      checkInterval: checkInterval,
      progressThrottle: Duration.zero,
    );
  }

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 5));

  Future<void> dispose() async {
    await cubit.close();
  }
}

/// Stands in for the main layout telling the cubit about login / logout.
class LoginSwitch {
  final UpdateCubit Function() _cubit;

  LoginSwitch(this._cubit);

  void add(bool loggedIn) => _cubit().loggedInChanged(loggedIn);
}
