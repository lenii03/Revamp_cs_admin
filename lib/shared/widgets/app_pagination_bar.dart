import 'package:flutter/material.dart';

import '../../core/theme/src/app_colors.dart';
import '../../core/theme/theme.dart';

/// Server-side pagination bar with the same controls as the old CS Admin:
/// page size 30/50/75/100, "x - y of N entries", first/prev/next/last.
class AppPaginationBar extends StatelessWidget {
  const AppPaginationBar({
    super.key,
    required this.page,
    required this.pageSize,
    required this.totalItems,
    required this.totalPages,
    required this.onPageChanged,
    required this.onPageSizeChanged,
    this.enabled = true,
    this.pageSizeOptions = const [30, 50, 75, 100],
  });

  final int page;
  final int pageSize;
  final int totalItems;
  final int totalPages;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onPageSizeChanged;
  final bool enabled;
  final List<int> pageSizeOptions;

  bool get _canGoPrevious => enabled && page > 1;
  bool get _canGoNext => enabled && page < totalPages;

  int get _firstEntry => totalItems == 0 ? 0 : (page - 1) * pageSize + 1;
  int get _lastEntry {
    final end = page * pageSize;
    return end > totalItems ? totalItems : end;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = Theme.of(context).textTheme.bodyLarge?.color;
    final subTextColor = Theme.of(
      context,
    ).extension<ThemeColors>()?.unselectedLabel;
    final containerColor = Theme.of(
      context,
    ).extension<ThemeColors>()?.appContainerBackground;
    final separatorColor = isDark
        ? AppColors.separatorDark
        : AppColors.separatorLight;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text("Show", style: TextStyle(color: subTextColor, fontSize: 13)),
              const SizedBox(width: 8),
              Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: containerColor,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: separatorColor),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int>(
                    value: pageSizeOptions.contains(pageSize)
                        ? pageSize
                        : pageSizeOptions.first,
                    dropdownColor: containerColor,
                    icon: Icon(Icons.arrow_drop_down, color: textColor),
                    style: TextStyle(
                      color: textColor,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                    items: pageSizeOptions.map((int value) {
                      return DropdownMenuItem<int>(
                        value: value,
                        child: Text("$value"),
                      );
                    }).toList(),
                    onChanged: enabled
                        ? (newValue) {
                            if (newValue != null) onPageSizeChanged(newValue);
                          }
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '$_firstEntry - $_lastEntry of $totalItems entries',
                style: TextStyle(color: subTextColor, fontSize: 13),
              ),
            ],
          ),
          Row(
            children: [
              _NavButton(
                icon: Icons.first_page_rounded,
                isEnabled: _canGoPrevious,
                onTap: () => onPageChanged(1),
              ),
              const SizedBox(width: 4),
              _NavButton(
                icon: Icons.keyboard_arrow_left_rounded,
                isEnabled: _canGoPrevious,
                onTap: () => onPageChanged(page - 1),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${totalPages == 0 ? 0 : page} of $totalPages',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _NavButton(
                icon: Icons.keyboard_arrow_right_rounded,
                isEnabled: _canGoNext,
                onTap: () => onPageChanged(page + 1),
              ),
              const SizedBox(width: 4),
              _NavButton(
                icon: Icons.last_page_rounded,
                isEnabled: _canGoNext,
                onTap: () => onPageChanged(totalPages),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.icon,
    required this.isEnabled,
    required this.onTap,
  });

  final IconData icon;
  final bool isEnabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final enabledBgColor = Theme.of(
      context,
    ).extension<ThemeColors>()?.appContainerBackground;
    final disabledBgColor = isDark
        ? AppColors.systemBackgroundDark.withValues(alpha: 0.3)
        : AppColors.lighterGrey.withValues(alpha: 0.5);
    final borderColor = isDark
        ? AppColors.separatorDark
        : AppColors.separatorLight;
    final iconColor = isEnabled
        ? Theme.of(context).iconTheme.color
        : Colors.grey.withValues(alpha: 0.5);

    return InkWell(
      onTap: isEnabled ? onTap : null,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isEnabled ? enabledBgColor : disabledBgColor,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isEnabled ? borderColor : Colors.transparent,
          ),
        ),
        child: Icon(icon, color: iconColor, size: 18),
      ),
    );
  }
}
