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
    ),
  );
  return confirmed ?? false;
}
