import 'package:flutter/material.dart';

import '../brand_config.dart';

/// Danareksa (PT BRI Danareksa Sekuritas) CS Admin brand configuration.
class DanareksaConfig extends BrandConfig {
  @override
  String get brandId => 'danareksa';

  @override
  String get appName => 'CS Admin';

  @override
  String get securitiesCode => 'OD';

  @override
  String get securitiesName => 'PT BRI Danareksa Sekuritas';

  @override
  String get execName => 'cs_admin.exe';

  @override
  String get bundleId => 'com.danareksa.csadmin';

  @override
  String get innoSetupAppId => '{{9F7D3C14-2B8E-4A91-B53D-61E04C8B2A44}';

  @override
  Color get primaryColor => const Color(0xFF00529C);

  @override
  Color get primaryLightColor => const Color(0xFF00529C);

  @override
  Color get primaryDarkColor => const Color(0xFF38BDF8);

  @override
  bool get useAppUpdate => false;

  @override
  String? get appcastUrl => null;
}
