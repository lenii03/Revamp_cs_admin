import '../entities/appcast_release.dart';

enum UpdateFailureKind { download, verify }

/// Download or verification of an update package failed.
class UpdateInstallException implements Exception {
  final UpdateFailureKind kind;
  final String message;

  const UpdateInstallException(this.kind, this.message);

  @override
  String toString() => 'UpdateInstallException(${kind.name}): $message';
}

/// The user cancelled the download.
class UpdateCancelledException implements Exception {
  const UpdateCancelledException();
}

abstract interface class UpdateInstaller {
  /// The value matched against `sparkle:os` (`windows`).
  String get platform;

  /// Downloads [release], checks its size and signature, and returns the
  /// local file path. Reuses an earlier verified download.
  Future<String> download(
    AppcastRelease release, {
    void Function(int received, int total)? onProgress,
  });

  /// Cancels the running [download], if any.
  void cancelDownload();

  /// Starts the hidden helper that replaces the app folder from [file] and
  /// relaunches the app. Returns when the helper is running; the caller then
  /// quits the app.
  Future<void> launch(String file, AppcastRelease release);

  /// Removes old downloads.
  Future<void> cleanup();
}
