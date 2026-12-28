import 'package:el_csadmin/app_config/app_config.dart';
import 'package:el_csadmin/core/network/server_config.dart';
import 'package:flutter/foundation.dart';

/// Auto-update settings, resolved from `--dart-define` /
/// `--dart-define-from-file=config/<env>.json` with fallback to the active
/// [AppConfig] brand configuration.
///
/// Resolution order:
/// 1. Explicit `APPCAST_URL` from `--dart-define` (e.g. `config/local.json`
///    for local mock server testing or explicit override).
/// 2. Active brand's `AppConfig.appcastUrl` or default server origin
///    (`{origin}/appcast/cs-admin/appcast.xml`) when `AppConfig.useAppUpdate`
///    is enabled (disabled in debug mode unless
///    `AppConfig.enableAppUpdateInDebug` is true).
/// 3. Empty string -> auto-update disabled.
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

  /// Resolves update settings using `--dart-define` first, falling back to
  /// [AppConfig] when the active brand has auto-update enabled.
  factory AppUpdateConfig.resolved({bool? isDebug}) {
    const env = AppUpdateConfig.fromEnvironment();
    if (env.appcastUrl.trim().isNotEmpty) {
      return env;
    }
    final debugMode = isDebug ?? kDebugMode;
    final allowedInMode = !debugMode || AppConfig.enableAppUpdateInDebug;
    var brandUrl = '';
    if (AppConfig.useAppUpdate && allowedInMode) {
      brandUrl = (AppConfig.appcastUrl ?? '').trim();
      if (brandUrl.isEmpty) {
        final defaultServer = AppConfig.defaultServer;
        if (defaultServer != null) {
          final presetUrl = (defaultServer.appcastUrl ?? '').trim();
          brandUrl = presetUrl.isNotEmpty
              ? presetUrl
              : (ServerAddress.parse(
                      defaultServer.address,
                      secure: defaultServer.isSecure,
                    ).appcastUri?.toString() ??
                    '');
        }
      }
    }
    return AppUpdateConfig(
      appcastUrl: brandUrl,
      initialDelaySeconds: env.initialDelaySeconds,
      checkIntervalMinutes: env._checkIntervalMinutes,
      remindAfterHours: env.remindAfterHours,
    );
  }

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
