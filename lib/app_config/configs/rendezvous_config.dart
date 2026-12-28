import '../brand_config.dart';

/// Canonical Rendezvous CS Admin brand configuration.
class RendezvousConfig extends BrandConfig {
  @override
  String get brandId => 'rendezvous';

  @override
  String get appName => 'CS Admin';

  @override
  String get securitiesCode => 'RDV';

  @override
  String get securitiesName => 'Rendezvous Online Trading';

  @override
  String get execName => 'cs_admin.exe';

  @override
  String get bundleId => 'com.rendezvous.csadmin';

  @override
  String get innoSetupAppId => '{{5B6A2E31-7D4C-4B9E-8F1A-10C8D4E2F901}';

  @override
  bool get useAppUpdate => false;

  @override
  String? get appcastUrl => null;

  // Example default server preset (leave empty for manual configuration only):
  // @override
  // List<BrandServerPreset> get defaultServers => const [
  //   BrandServerPreset(
  //     id: 'primary',
  //     name: 'Primary',
  //     address: '192.168.10.10:8080/csAdmin',
  //     isSecure: false,
  //     isDefault: true,
  //   ),
  // ];
}
