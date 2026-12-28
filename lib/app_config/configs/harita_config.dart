import 'package:flutter/material.dart';

import '../brand_config.dart';

/// Harita (PT. Harita Kencana Sekuritas) CS Admin brand configuration.
class HaritaConfig extends BrandConfig {
  @override
  String get brandId => 'harita';

  @override
  String get appName => 'CS Admin';

  @override
  String get securitiesCode => 'AF';

  @override
  String get securitiesName => 'PT. Harita Kencana Sekuritas';

  @override
  String get execName => 'cs_admin.exe';

  @override
  String get bundleId => 'com.harita.csadmin';

  @override
  String get innoSetupAppId => '{{C41E9B82-6A2D-4F55-9C0E-73B82A4D1F33}';

  @override
  Color get primaryColor => const Color(0xFF087A3D);

  @override
  Color get primaryLightColor => const Color(0xFF087A3D);

  @override
  Color get primaryDarkColor => const Color(0xFF10B981);

  @override
  bool get useAppUpdate => false;

  @override
  String? get appcastUrl => null;
}
