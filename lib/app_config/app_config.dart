import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'active_brand_config.g.dart';
import 'brand_config.dart';

export 'brand_config.dart';
export 'brand_registry.dart';

/// Global application brand configuration.
///
/// Provides direct static access to the currently active white-label brand:
/// ```dart
/// final appName = AppConfig.appName;
/// final primary = AppConfig.primaryColor;
/// ```
abstract final class AppConfig {
  @visibleForTesting
  static BrandConfig? overrideConfig;

  static BrandConfig get _active => overrideConfig ?? activeBrandConfig;

  /// The active [BrandConfig] instance.
  static BrandConfig get I => _active;

  // Identity & Binary
  static String get brandId => _active.brandId;
  static String get appName => _active.appName;
  static String get securitiesCode => _active.securitiesCode;
  static String get securitiesName => _active.securitiesName;
  static String get execName => _active.execName;
  static String get bundleId => _active.bundleId;
  static String get innoSetupAppId => _active.innoSetupAppId;
  static String get appGuid => _active.appGuid;

  // Branded Visual Assets
  static String get imageCompanyLogo => _active.imageCompanyLogo;
  static String get imageLoginIllustration => _active.imageLoginIllustration;

  // Login Screen Texts
  static String get loginTitle => _active.loginTitle;
  static String get loginSubtitle => _active.loginSubtitle;

  // Theme Color Overrides
  static Color get primaryColor => _active.primaryColor;
  static Color get primaryLightColor => _active.primaryLightColor;
  static Color get primaryDarkColor => _active.primaryDarkColor;
  static Color get onPrimaryColor => _active.onPrimaryColor;
  static Color get onPrimaryLightColor => _active.onPrimaryLightColor;
  static Color get onPrimaryDarkColor => _active.onPrimaryDarkColor;

  // Server Configuration (Default + Custom)
  static List<BrandServerPreset> get defaultServers =>
      _active.visibleDefaultServers;
  static BrandServerPreset? get defaultServer => _active.defaultServer;

  // Auto-Update
  static bool get useAppUpdate => !kIsWeb && _active.useAppUpdate;
  static bool get enableAppUpdateInDebug =>
      !kIsWeb && _active.enableAppUpdateInDebug;
  static String? get appcastUrl => _active.appcastUrl;
  static String get windowsUpdatePublicKeyAsset =>
      _active.windowsUpdatePublicKeyAsset;
}
