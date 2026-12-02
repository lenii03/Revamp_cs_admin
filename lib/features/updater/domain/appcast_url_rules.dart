class AppcastUrlRules {
  const AppcastUrlRules._();

  /// The parsed URL when it is http(s) with a host, otherwise null.
  /// http is accepted on any host, like the OLT app (internal servers).
  static Uri? parse(String? url) {
    final text = url?.trim() ?? '';
    if (text.isEmpty) return null;
    final uri = Uri.tryParse(text);
    if (uri == null || !uri.hasAuthority || uri.host.isEmpty) return null;
    final scheme = uri.scheme.toLowerCase();
    return scheme == 'https' || scheme == 'http' ? uri : null;
  }

  static bool isAllowed(String? url) => parse(url) != null;

  /// The folder of an appcast address (where the release files go), without
  /// a trailing slash: `http://h/cs-admin/appcast.xml` -> `http://h/cs-admin`.
  /// Null when [appcastUrl] is not usable.
  static String? folderOf(String? appcastUrl) {
    final uri = parse(appcastUrl);
    if (uri == null) return null;
    final segments = [...uri.pathSegments];
    if (segments.isNotEmpty) segments.removeLast();
    // Built anew: Uri.replace(query: null) would keep the query.
    final folder = Uri(
      scheme: uri.scheme,
      userInfo: uri.userInfo,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
      pathSegments: segments.where((s) => s.isNotEmpty),
    );
    return folder.toString().replaceAll(RegExp(r'/+$'), '');
  }
}
