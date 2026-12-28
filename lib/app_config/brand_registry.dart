import 'brand_config.dart';
import 'configs/danareksa_config.dart';
import 'configs/evergreen_config.dart';
import 'configs/harita_config.dart';
import 'configs/rendezvous_config.dart';

/// Registry of all supported white-label CS Admin brand configurations.
abstract final class BrandRegistry {
  /// All registered brand configurations.
  static final List<BrandConfig> all = [
    RendezvousConfig(),
    EvergreenConfig(),
    HaritaConfig(),
    DanareksaConfig(),
  ];

  /// Find a brand configuration by its [brandId].
  static BrandConfig? findById(String brandId) {
    final normalized = brandId.trim().toLowerCase();
    for (final config in all) {
      if (config.brandId.toLowerCase() == normalized) {
        return config;
      }
    }
    return null;
  }

  /// Whether a brand with [brandId] is registered.
  static bool hasBrand(String brandId) => findById(brandId) != null;
}
