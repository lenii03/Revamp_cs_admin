import 'package:flutter/material.dart';

import '../../../../core/theme/src/app_colors.dart';
import '../../../../core/theme/theme.dart';

/// Colors and shapes shared by the dashboard cards and panels, for the light
/// and the dark theme. Appearance only: no behavior lives here.
class DashboardPalette {
  const DashboardPalette._({
    required this.isDark,
    required this.text,
    required this.subText,
  });

  factory DashboardPalette.of(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return DashboardPalette._(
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

  Color get surface =>
      isDark ? AppColors.cardDark : AppColors.systemGroupedBackgroundLight;
  Color get border =>
      isDark ? AppColors.separatorDark : AppColors.separatorLight;
  Color get avatar =>
      isDark ? const Color(0xFF16222D) : const Color(0xFFF1F5F9);

  Color get accent => isDark ? AppColors.primaryDark : AppColors.primaryLight;
  Color get indigo =>
      isDark ? const Color(0xFF818CF8) : const Color(0xFF4F46E5);
  Color get amber =>
      isDark ? AppColors.systemOrangeDark : const Color(0xFFD97706);
  Color get pink => isDark ? const Color(0xFFF472B6) : const Color(0xFFDB2777);
  Color get success =>
      isDark ? AppColors.systemGreenDark : AppColors.systemGreenLight;
  Color get pending =>
      isDark ? const Color(0xFFFCD34D) : const Color(0xFFB45309);
  Color get error =>
      isDark ? AppColors.destructiveRedDark : AppColors.destructiveRedLight;

  BoxDecoration panel() => BoxDecoration(
    color: surface,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: border),
  );
}

/// Title row at the top of a dashboard panel, with an optional action on the
/// right, and the line under it.
class DashboardPanelHeader extends StatelessWidget {
  const DashboardPanelHeader({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = DashboardPalette.of(context);
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: palette.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.text,
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
