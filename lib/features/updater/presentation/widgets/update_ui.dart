import 'dart:io';

import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:el_csadmin/core/theme/src/app_colors.dart';
import 'package:el_csadmin/core/theme/theme.dart';
import 'package:el_csadmin/features/updater/domain/entities/appcast_release.dart';
import 'package:el_csadmin/features/updater/presentation/bloc/update_cubit.dart';
import 'package:flutter/material.dart';

/// Texts of the update feature (CS Admin is English only).
abstract final class UpdateTexts {
  static const title = 'Updates';
  static const subtitle = 'Install new versions of CS Admin.';
  static const installedVersion = 'Installed version';
  static const lastChecked = 'Last checked';
  static const never = 'Never';
  static const checkNow = 'Check for Updates';

  static const historyTitle = 'Update history';
  static const historyEmpty = 'No releases yet.';
  static const tagInstalled = 'Installed';
  static const tagLatest = 'Latest';
  static const tagCritical = 'Important';
  static const tagForced = 'Required';

  static const promptAvailable = 'Update available';
  static const promptCritical = 'Important update';
  static const promptDownloading = 'Downloading update';
  static const promptReady = 'Update ready to install';
  static String promptAvailableMessage(String version) =>
      'Version $version is available.';
  static String promptReadyMessage(String version) =>
      'Version $version has been downloaded. Restart CS Admin to install it.';

  static const details = 'Details';
  static const updateNow = 'Update Now';
  static const restart = 'Restart';
  static const later = 'Later';
  static const skip = 'Skip This Version';
  static const cancel = 'Cancel';
  static const retry = 'Try Again';
  static const manualDownload = 'Download Manually';
  static const fullNotes = 'Full Release Notes';
  static const changeServer = 'Change Server';
  static const closeApp = 'Close CS Admin';
  static const close = 'Close';

  static String detailsTitle(String version) => 'Version $version';
  static const currentVersion = 'Current version';
  static const newVersion = 'New version';
  static const published = 'Released';
  static const size = 'Size';
  static const noNotes = 'No release notes.';
  static const hintRestart =
      'CS Admin closes and reopens automatically. Save your work first.';
  static const hintCritical = 'This update is important and cannot be skipped.';

  static const tooltipAvailable = 'Update available';
  static String tooltipDownloading(int percent) =>
      'Downloading update ($percent%)';
  static const tooltipReady = 'Update ready to install';

  static String loginNoticeAvailable(String version) =>
      'Version $version is available';
  static String loginNoticeReady(String version) =>
      'Version $version is ready to install';

  static const gateTitle = 'Update required';
  static String gateMessage(String latest, String current) =>
      'Version $latest is required. Version $current can no longer be used.';
  static const gateHint = 'You can log in again after the update is installed.';

  static String notice(UpdateNotice notice) => switch (notice) {
    UpdateNotice.upToDate => 'You already have the latest version.',
    UpdateNotice.checkFailed => 'Could not reach the update server.',
    UpdateNotice.installFailed => 'The update could not be started.',
    UpdateNotice.downloadFailed => 'The update could not be downloaded.',
    UpdateNotice.verifyFailed =>
      'The update package failed the security check and was discarded.',
    UpdateNotice.showDetails => '',
  };

  static String status(UpdateState state) {
    final version = state.release?.displayVersion ?? '';
    return switch (state.status) {
      UpdateStatus.unsupported =>
        'Automatic updates are not available in this build.',
      UpdateStatus.idle => 'Not checked yet',
      UpdateStatus.checking => 'Checking for updates...',
      UpdateStatus.upToDate => 'You are using the latest version',
      UpdateStatus.available => 'Version $version is available',
      UpdateStatus.downloading => 'Downloading version $version...',
      UpdateStatus.ready => 'Version $version is ready to install',
      UpdateStatus.installing => 'Installing the update...',
      UpdateStatus.failed => 'Could not check for updates',
    };
  }
}

/// Colours of the update widgets, taken from the CS Admin theme.
class UpdateColors {
  final Color container;
  final Color inner;
  final Color text;
  final Color secondaryText;
  final Color separator;
  final Color primary;
  final Color success;
  final Color warning;
  final Color failure;

  const UpdateColors._({
    required this.container,
    required this.inner,
    required this.text,
    required this.secondaryText,
    required this.separator,
    required this.primary,
    required this.success,
    required this.warning,
    required this.failure,
  });

  factory UpdateColors.of(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final colors = theme.extension<ThemeColors>();
    return UpdateColors._(
      container: colors?.appContainerBackground ?? theme.cardColor,
      inner: theme.scaffoldBackgroundColor,
      text:
          theme.textTheme.bodyLarge?.color ??
          (isDark ? AppColors.textColorDark : AppColors.textColorLight),
      secondaryText: isDark
          ? AppColors.secondaryTextColorDark
          : AppColors.secondaryTextColorLight,
      separator: theme.colorScheme.outlineVariant,
      primary: theme.colorScheme.primary,
      success: isDark ? AppColors.systemGreenDark : AppColors.systemGreenLight,
      warning: isDark
          ? AppColors.systemOrangeDark
          : AppColors.systemOrangeLight,
      failure: isDark
          ? AppColors.destructiveRedDark
          : AppColors.destructiveRedLight,
    );
  }
}

/// Shared helpers for the update widgets.
abstract final class UpdateUi {
  /// Main action (Update Now / Restart), like the other CS Admin primary
  /// buttons.
  static ButtonStyle primaryButton(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ElevatedButton.styleFrom(
      backgroundColor: colorScheme.primary,
      foregroundColor: colorScheme.onPrimary,
      elevation: 0,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      textStyle: const TextStyle(fontWeight: FontWeight.w700),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    );
  }

  static String notesOf(AppcastRelease release) => release.notesFor('en');

  static String formatBytes(int bytes) {
    if (bytes <= 0) return '-';
    const units = ['B', 'KB', 'MB', 'GB'];
    var value = bytes.toDouble();
    var unit = 0;
    while (value >= 1024 && unit < units.length - 1) {
      value /= 1024;
      unit++;
    }
    return '${value.toStringAsFixed(unit == 0 ? 0 : 1)} ${units[unit]}';
  }

  static String _two(int value) => value.toString().padLeft(2, '0');

  /// `dd-MM-yyyy`, like the other CS Admin dates.
  static String formatDate(DateTime? date) {
    if (date == null) return '-';
    final d = date.toLocal();
    return '${_two(d.day)}-${_two(d.month)}-${d.year}';
  }

  /// `dd-MM-yyyy HH:mm`.
  static String formatDateTime(DateTime? date) {
    if (date == null) return UpdateTexts.never;
    final d = date.toLocal();
    return '${formatDate(d)} ${_two(d.hour)}:${_two(d.minute)}';
  }

  /// Opens [url] in the default browser.
  static Future<void> open(Uri url) async {
    try {
      await Process.start('rundll32', [
        'url.dll,FileProtocolHandler',
        url.toString(),
      ], mode: ProcessStartMode.detached);
    } catch (e) {
      WLog.error(name: LogId.updater, description: 'Cannot open $url: $e');
    }
  }
}

/// Small coloured label (Installed / Latest / Important / Required).
class UpdateTag extends StatelessWidget {
  final String label;
  final Color color;

  const UpdateTag({super.key, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Release notes as themed plain text (never a WebView / native HTML).
class UpdateNotesText extends StatelessWidget {
  final String notes;

  const UpdateNotesText(this.notes, {super.key});

  @override
  Widget build(BuildContext context) {
    final colors = UpdateColors.of(context);
    final empty = notes.trim().isEmpty;
    return Text(
      empty ? UpdateTexts.noNotes : notes,
      style: TextStyle(
        color: empty ? colors.secondaryText : colors.text,
        fontSize: 13,
        height: 1.5,
        decoration: TextDecoration.none,
      ),
    );
  }
}
