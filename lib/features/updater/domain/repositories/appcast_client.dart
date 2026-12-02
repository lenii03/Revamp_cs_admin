import '../entities/appcast_release.dart';

abstract interface class AppcastClient {
  /// Every release in [feed] for [platform] (`windows`), newest first.
  /// Throws when the server cannot be reached or has no usable appcast.xml.
  Future<List<AppcastRelease>> releases(Uri feed, String platform);
}
