/// Auto-update settings, read from `--dart-define-from-file=config/<env>.json`
/// like the OLT app.
///
/// - `config/prod.json`: release builds for users (the release tool uses it).
/// - `config/local.json`: the mock update server on this computer.
/// - `config/dev.json` (or no config at all): APPCAST_URL is empty, so
///   development builds never check for or download a release.
///
/// APPCAST_URL is the full address of appcast.xml on the one update server
/// (for example `http://host:port/cs-admin/appcast.xml`). Empty or not
/// http(s) turns auto update off.
class AppUpdateConfig {
  final String appcastUrl;
  final int initialDelaySeconds;
  final int _checkIntervalMinutes;
  final int remindAfterHours;

  const AppUpdateConfig({
    this.appcastUrl = '',
    this.initialDelaySeconds = 120,
    int checkIntervalMinutes = 60,
    this.remindAfterHours = 24,
  }) : _checkIntervalMinutes = checkIntervalMinutes;

  const AppUpdateConfig.fromEnvironment()
    : appcastUrl = const String.fromEnvironment('APPCAST_URL'),
      initialDelaySeconds = const int.fromEnvironment(
        'APPCAST_INITIAL_DELAY_SECONDS',
        defaultValue: 120,
      ),
      _checkIntervalMinutes = const int.fromEnvironment(
        'APPCAST_CHECK_INTERVAL_MINUTES',
        defaultValue: 60,
      ),
      remindAfterHours = const int.fromEnvironment(
        'APPCAST_REMIND_AFTER_HOURS',
        defaultValue: 24,
      );

  /// The appcast address, or null when auto update is off (empty, not
  /// http(s), or without a host). http is fine on any host, like OLT.
  Uri? get feedUri {
    final uri = Uri.tryParse(appcastUrl.trim());
    if (uri == null || !uri.hasAuthority || uri.host.isEmpty) return null;
    final scheme = uri.scheme.toLowerCase();
    return scheme == 'https' || scheme == 'http' ? uri : null;
  }

  bool get isEnabled => feedUri != null;

  /// Clamped to 60..10080 minutes (1 hour .. 1 week).
  int get checkIntervalMinutes => _checkIntervalMinutes.clamp(60, 10080);

  Duration get initialDelay =>
      Duration(seconds: initialDelaySeconds < 0 ? 0 : initialDelaySeconds);
  Duration get checkInterval => Duration(minutes: checkIntervalMinutes);
  Duration get remindAfter =>
      Duration(hours: remindAfterHours < 0 ? 0 : remindAfterHours);
}
