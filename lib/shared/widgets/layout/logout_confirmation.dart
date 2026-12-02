import 'package:flutter/material.dart';

import '../app_notice_dialog.dart';

/// Asks before logging out, with the old CS Admin question and answers.
Future<bool> confirmLogout(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => const AppConfirmationDialog(
      title: 'Log Out',
      message: 'Are you sure you want to log out?',
      confirmLabel: 'Yes',
      cancelLabel: 'No',
      isDestructive: true,
      icon: Icons.logout_rounded,
    ),
  );
  return confirmed ?? false;
}

/// Asks before closing the window, with the old CS Admin question and answers.
Future<bool> confirmCloseWindow(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => const AppConfirmationDialog(
      title: 'Close',
      message: 'Are you sure you want to close this window?',
      confirmLabel: 'Yes',
      cancelLabel: 'No',
      isDestructive: true,
      icon: Icons.power_settings_new_rounded,
    ),
  );
  return confirmed ?? false;
}
