import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Optional server preset configured per white-label brand.
class BrandServerPreset {
  const BrandServerPreset({
    required this.id,
    required this.name,
    required this.address,
    this.isSecure = false,
    this.isDefault = false,
    this.isDebugOnly = false,
    this.appcastUrl,
  });

  final String id;
  final String name;

  /// Host, optional port, and optional path (e.g. `192.168.10.10:8080` or
  /// `cs.example.com:29001/csAdmin`). May also include `http://` or `https://`.
  final String address;
  final bool isSecure;
  final bool isDefault;
  final bool isDebugOnly;

  /// Optional per-server `appcast.xml` URL override. When null or empty,
  /// auto-update derives `<origin>/appcast/cs-admin/appcast.xml` from [address].
  final String? appcastUrl;
}

/// Abstract base contract for all white-label CS Admin brand configurations.
abstract class BrandConfig {
  // Identity & Binary
  String get brandId;
  String get appName => 'CS Admin';
  String get securitiesCode;
  String get securitiesName;
  String get execName => 'cs_admin.exe';
  String get bundleId;

  /// Inno Setup installer unique application GUID (with Inno Setup escape syntax).
  String get innoSetupAppId;

  /// Alias for [innoSetupAppId].
  String get appGuid => innoSetupAppId;

  // Branded Visual Assets
  String get imageCompanyLogo => 'assets/images/launcher_logo.png';
  String get imageLoginIllustration => 'assets/images/login_illustration.png';

  // Login Screen Texts
  String get loginTitle => 'Login Screen';
  String get loginSubtitle => 'Enter your credentials to continue.';

  // Theme Color Overrides
  Color get primaryColor => const Color(0xFF06B6D4);
  Color get primaryLightColor => primaryColor;
  Color get primaryDarkColor => const Color(0xFF22D3EE);
  Color get onPrimaryColor => contrastOn(primaryColor);
  Color get onPrimaryLightColor => contrastOn(primaryLightColor);
  Color get onPrimaryDarkColor => contrastOn(primaryDarkColor);

  /// Picks whichever foreground ([light] or [dark]) has the higher WCAG
  /// contrast ratio against [background].
  static Color contrastOn(
    Color background, {
    Color light = const Color(0xFFFFFFFF),
    Color dark = const Color(0xFF04232B),
  }) {
    final bgLum = background.computeLuminance();
    final lightRatio = (light.computeLuminance() + 0.05) / (bgLum + 0.05);
    final darkRatio = (bgLum + 0.05) / (dark.computeLuminance() + 0.05);
    return lightRatio >= darkRatio ? light : dark;
  }

  // Server Configuration (Default + Custom)
  /// Optional preset servers offered in Server Settings and used as fallback
  /// when no custom server has been saved yet.
  List<BrandServerPreset> get defaultServers => const [];

  /// Visible presets for the current build mode (hides debug-only presets in
  /// release builds).
  List<BrandServerPreset> get visibleDefaultServers => defaultServers
      .where((server) => !server.isDebugOnly || kDebugMode)
      .toList(growable: false);

  /// Default server preset when the user has not saved a custom server yet.
  BrandServerPreset? get defaultServer {
    final visible = visibleDefaultServers;
    if (visible.isEmpty) return null;
    for (final server in visible) {
      if (server.isDefault) return server;
    }
    return visible.first;
  }

  // Windows Auto-Update (Appcast + ECDSA P-256)
  bool get useAppUpdate => false;
  bool get enableAppUpdateInDebug => false;

  /// Full `appcast.xml` URL for this brand's Windows auto-update feed.
  /// Can still be overridden at build time via `--dart-define=APPCAST_URL=...`
  /// or `--dart-define-from-file=config/<env>.json`.
  String? get appcastUrl => null;

  /// Flutter asset path to the PEM-encoded ECDSA P-256 public key used to
  /// verify `sparkle:ecdsaSignature` on downloaded Windows ZIP archives.
  String get windowsUpdatePublicKeyAsset =>
      'assets/update/windows_update_pub.pem';
}
