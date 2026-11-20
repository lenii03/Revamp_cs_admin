import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

class WindowsManageHelper {
  const WindowsManageHelper._();

  static const Size _loginSize = Size(800, 460);

  static final bool _isDesktop =
      !kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS);

  static Future<void> setLoginWindow() async {
    if (!_isDesktop) return;

    await windowManager.ensureInitialized();
    await windowManager.waitUntilReadyToShow();

    if (await windowManager.isMaximized()) {
      await windowManager.unmaximize();
    }
    // Like old CS Admin, the login window keeps its first size: it cannot
    // be resized or maximized.
    await windowManager.setMinimumSize(_loginSize);
    await windowManager.setSize(_loginSize);
    await windowManager.center();
    await windowManager.setResizable(false);
    await windowManager.setMaximizable(false);
    await windowManager.setAsFrameless();
    await windowManager.setBackgroundColor(Colors.transparent);
    await windowManager.show();
    await windowManager.focus();
  }

  static Future<void> setMainWindow() async {
    if (!_isDesktop) return;

    await windowManager.ensureInitialized();
    await windowManager.waitUntilReadyToShow();
    if (await windowManager.isMaximized()) {
      await windowManager.unmaximize();
    }
    await windowManager.setMinimumSize(const Size(1100, 700));
    await windowManager.setSize(const Size(1280, 800));
    await windowManager.center();
    await windowManager.setResizable(true);
    await windowManager.setMaximizable(true);
    await windowManager.setAsFrameless();
    await windowManager.setBackgroundColor(Colors.transparent);
    await windowManager.show();
    await windowManager.focus();
  }

  static Future<void> toggleFullScreen() async {
    if (!_isDesktop) return;

    await windowManager.ensureInitialized();
    if (await windowManager.isMaximized()) {
      await windowManager.unmaximize();
    } else if (await windowManager.isMaximizable()) {
      await windowManager.maximize();
    }
  }
}
