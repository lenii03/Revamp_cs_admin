import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:flutter/widgets.dart';

/// Logs dialogs that were windows in the old CS Admin. Those dialogs pass their
/// old window id as `RouteSettings.name`; other routes stay out of the log.
class CsLogNavigatorObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    final id = _windowId(route);
    if (id != null) {
      WLog.info(name: LogId.mdi, description: 'Open Windows :: $id');
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _logClose(route);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _logClose(route);
  }

  void _logClose(Route<dynamic> route) {
    final id = _windowId(route);
    if (id != null) {
      WLog.info(name: LogId.mdi, description: 'Close Windows :: $id');
    }
  }

  String? _windowId(Route<dynamic> route) {
    final name = route.settings.name;
    return name != null && name.startsWith('ID.') ? name : null;
  }
}
