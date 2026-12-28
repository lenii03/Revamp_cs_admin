import 'package:flutter/material.dart';

import '../brand_config.dart';

/// Evergreen (PT Evergreen Sekuritas Indonesia) CS Admin brand configuration.
class EvergreenConfig extends BrandConfig {
  @override
  String get brandId => 'evergreen';

  @override
  String get appName => 'CS Admin';

  @override
  String get securitiesCode => 'EL';

  @override
  String get securitiesName => 'PT Evergreen Sekuritas Indonesia';

  @override
  String get execName => 'cs_admin.exe';

  @override
  String get bundleId => 'com.evergreen.csadmin';

  @override
  String get innoSetupAppId => '{{8E2C4D71-3F9A-4C62-A71B-42F91D6C0E22}';

  @override
  Color get primaryColor => const Color(0xFF06B6D4);

  @override
  Color get primaryLightColor => const Color(0xFF007D9F);

  @override
  Color get primaryDarkColor => const Color(0xFF06B6D4);

  // Color get primaryColor => const Color(0xFF06B6D4);
  // Color get primaryLightColor => primaryColor;
  // Color get primaryDarkColor => const Color(0xFF22D3EE);
  // Color get onPrimaryColor => const Color(0xFFFFFFFF);

  @override
  bool get useAppUpdate => true;

  @override
  List<BrandServerPreset> get defaultServers => const [
    BrandServerPreset(
      id: 'Primary',
      name: 'Primary',
      address: 'greenvest.evergreensekuritas.co.id:29001/csAdmin',
      isSecure: true,
      isDefault: true,
      // appcastUrl:'https://greenvest.evergreensekuritas.co.id:29001/appcast/cs-admin/appcast.xml',
    ),
  ];
}
