import 'package:flutter/material.dart';

import '../../core/theme/src/app_colors.dart';
import '../../core/theme/theme.dart';

/// Colors and shapes of the redesigned pages, for the light and the dark
/// theme. Appearance only: no behavior lives here.
class AppPalette {
  const AppPalette._({
    required this.isDark,
    required this.text,
    required this.subText,
  });

  factory AppPalette.of(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return AppPalette._(
      isDark: isDark,
      text:
          theme.textTheme.bodyLarge?.color ??
          (isDark ? AppColors.textColorDark : AppColors.textColorLight),
      subText:
          theme.extension<ThemeColors>()?.unselectedLabel ??
          (isDark
              ? AppColors.secondaryTextColorDark
              : AppColors.secondaryTextColorLight),
    );
  }

  final bool isDark;
  final Color text;
  final Color subText;

  static const double radius = 14;
  static const double controlRadius = 10;

  Color get surface =>
      isDark ? AppColors.cardDark : AppColors.systemGroupedBackgroundLight;
  Color get border =>
      isDark ? AppColors.separatorDark : AppColors.separatorLight;

  /// Background of neutral buttons and chips.
  Color get control =>
      isDark ? const Color(0xFF131E29) : const Color(0xFFF1F5F9);

  /// Faint marks, such as the "–" of a "no" flag.
  Color get faint => isDark ? const Color(0xFF3A4B5A) : const Color(0xFFCBD5E1);

  Color get accent => isDark ? AppColors.primaryDark : AppColors.primaryLight;
  Color get onAccent =>
      isDark ? AppColors.onPrimaryDark : AppColors.onPrimaryLight;
  Color get success =>
      isDark ? AppColors.systemGreenDark : AppColors.systemGreenLight;
  Color get warning =>
      isDark ? AppColors.systemOrangeDark : const Color(0xFFD97706);
  Color get error =>
      isDark ? AppColors.destructiveRedDark : AppColors.destructiveRedLight;
  Color get muted => isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8);

  BoxDecoration panel() => BoxDecoration(
    color: surface,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: border),
  );
}
