import 'package:flutter/material.dart';
import 'package:trina_grid/trina_grid.dart';
import '../../core/theme/src/app_colors.dart';
import '../../core/theme/theme.dart';

class AppDataGrid extends StatelessWidget {
  static const double _columnHeight = 48;
  static const double _rowHeight = 52;

  /// Horizontal scrollbar and borders, which also take height from the rows.
  static const double _chromeHeight = 16;

  final List<TrinaColumn> columns;
  final List<TrinaRow> rows;
  final void Function(TrinaGridOnLoadedEvent)? onLoaded;
  final void Function(TrinaRow row)? onRowDoubleTap;
  final void Function(dynamic event)? onSelected;
  final TrinaGridMode mode;
  final bool enableHeaderTools;
  final TrinaGridSelectingMode selectingMode;
  final TrinaAutoSizeMode autoSizeMode;

  /// Drops a scrollbar and the space it reserves when its content already fits,
  /// so the row lines reach the right edge.
  final bool hideUnneededScrollbars;

  /// In select modes the grid highlights the first row by itself. Set false when
  /// that row is not really selected.
  final bool autoSelectFirstRow;

  /// Background of the selected row; null keeps the theme's color.
  final Color? activatedColor;

  const AppDataGrid({
    super.key,
    required this.columns,
    required this.rows,
    this.onLoaded,
    this.onRowDoubleTap,
    this.onSelected,
    this.mode = TrinaGridMode.normal,
    this.enableHeaderTools = false,
    this.selectingMode = TrinaGridSelectingMode.row,
    this.autoSizeMode = TrinaAutoSizeMode.none,
    this.hideUnneededScrollbars = false,
    this.autoSelectFirstRow = true,
    this.activatedColor,
  });

  @override
  Widget build(BuildContext context) {
    if (!enableHeaderTools) {
      for (final column in columns) {
        column.enableContextMenu = false;
        column.enableDropToResize = false;
      }
    }

    final themePluto = Theme.of(context).extension<ThemePluto>();
    final textColor =
        Theme.of(context).textTheme.bodyLarge?.color ?? AppColors.textColorDark;

    Widget buildGrid({
      bool showVerticalScrollbar = true,
      bool showHorizontalScrollbar = true,
    }) => ClipRRect(
      key: ValueKey((showVerticalScrollbar, showHorizontalScrollbar)),
      borderRadius: BorderRadius.circular(12),
      child: TrinaGrid(
        mode: mode,
        columns: columns,
        rows: rows,
        onRowDoubleTap: onRowDoubleTap == null
            ? null
            : (event) {
                onRowDoubleTap!(event.row);
              },
        onSelected: onSelected,
        onLoaded: onLoaded,
        configuration: TrinaGridConfiguration(
          enableAutoSelectFirstRow: autoSelectFirstRow,
          selectingMode: selectingMode,
          columnSize: TrinaGridColumnSizeConfig(
            // Keep useful column widths instead of compressing every label.
            // The grid provides horizontal scrolling when the content is wider.
            autoSizeMode: autoSizeMode,
          ),
          scrollbar: TrinaGridScrollbarConfig(
            isAlwaysShown: true,
            showVertical: showVerticalScrollbar,
            showHorizontal: showHorizontalScrollbar,
            thumbColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.65),
            trackColor: Theme.of(
              context,
            ).colorScheme.outlineVariant.withValues(alpha: 0.45),
          ),
          style: TrinaGridStyleConfig(
            columnHeight: _columnHeight,
            rowHeight: _rowHeight,
            gridBackgroundColor:
                themePluto?.gridBackgroundColor ??
                AppColors.systemGroupedBackgroundDark,
            rowColor:
                themePluto?.rowColor ?? AppColors.systemGroupedBackgroundDark,
            gridBorderColor:
                themePluto?.gridBorderColor ?? AppColors.separatorDark,
            borderColor: themePluto?.borderColor ?? AppColors.separatorDark,
            // A table reads more calmly with row dividers only, rather than a
            // full spreadsheet grid.
            enableColumnBorderVertical: false,
            enableColumnBorderHorizontal: true,
            enableCellBorderVertical: false,
            enableCellBorderHorizontal: true,
            enableRowHoverColor: true,
            rowHoveredColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
            // The grid paints the selected row and then the clicked cell on
            // top of it with this same color. A see-through color would add
            // up twice on the clicked cell, so it is made solid first.
            activatedColor: Color.alphaBlend(
              activatedColor ??
                  themePluto?.activatedColor ??
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.2),
              themePluto?.rowColor ?? AppColors.systemGroupedBackgroundDark,
            ),
            activatedBorderColor:
                themePluto?.activatedBorderColor ?? Colors.transparent,
            menuBackgroundColor:
                themePluto?.menuBackgroundColor ??
                AppColors.systemBackgroundDark,
            iconColor: themePluto?.iconColor ?? AppColors.white,
            defaultCellPadding: const EdgeInsets.symmetric(horizontal: 14),
            cellTextStyle:
                themePluto?.cellTextStyle ?? const TextStyle(fontSize: 13),
            columnTextStyle: TextStyle(
              color: textColor,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );

    if (!hideUnneededScrollbars) return buildGrid();
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = _columnHeight + rows.length * _rowHeight + _chromeHeight;
        final width = columns.fold<double>(
          0,
          (sum, column) => sum + column.minWidth,
        );
        return buildGrid(
          showVerticalScrollbar: height > constraints.maxHeight,
          showHorizontalScrollbar: width > constraints.maxWidth,
        );
      },
    );
  }
}
