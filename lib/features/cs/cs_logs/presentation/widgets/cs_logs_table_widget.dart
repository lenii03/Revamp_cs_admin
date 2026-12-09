import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trina_grid/trina_grid.dart';
import '../../../../../core/utils/app_date_formatter.dart';
import '../../../../../shared/widgets/app_data_grid.dart';
import '../../../../../shared/widgets/app_palette.dart';
import '../../domain/entities/cs_log.dart';
import '../bloc/cs_logs_bloc.dart';
import '../bloc/cs_logs_event.dart';
import '../bloc/cs_logs_state.dart';

class CsLogsTableWidget extends StatelessWidget {
  const CsLogsTableWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = AppPalette.of(context);
    return Container(
      width: double.infinity,
      decoration: palette.panel(),
      child: BlocBuilder<CsLogsBloc, CsLogsState>(
        buildWhen: (previous, current) =>
            previous.status != current.status || previous.logs != current.logs,
        builder: (context, state) {
          if (state.isLoading || state.status == CsLogsStatus.initial) {
            return Center(
              child: CircularProgressIndicator(
                color: palette.accent,
                strokeWidth: 2.5,
              ),
            );
          }
          if (state.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    state.errorMessage,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: palette.error),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => context.read<CsLogsBloc>().add(
                      const FetchCsLogsEvent(),
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Reload'),
                  ),
                ],
              ),
            );
          }
          if (state.logs.isEmpty) {
            return Center(
              child: Text("No Data", style: TextStyle(color: palette.subText)),
            );
          }
          return LayoutBuilder(
            builder: (context, constraints) =>
                _buildLogTable(palette, state.logs, constraints.maxWidth),
          );
        },
      ),
    );
  }

  Widget _buildLogTable(
    AppPalette palette,
    List<CsLog> logs,
    double maxWidth,
  ) {
    double wLoginId = maxWidth * 0.14;
    double wOnlineId = maxWidth * 0.14;
    double wLogTime = maxWidth * 0.18;
    double wApprovalId = maxWidth * 0.12;
    double wLogType = maxWidth * 0.10;

    double wDescriptions =
        maxWidth -
        (wLoginId + wOnlineId + wLogTime + wApprovalId + wLogType) -
        5;

    Widget text(String value, {Color? color, FontWeight? weight}) => Text(
      value,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(color: color, fontWeight: weight, fontSize: 13),
    );

    // An empty value or an Approval Id of 0 means "none": a faint dash.
    Widget idRenderer(TrinaColumnRendererContext renderContext) {
      final value = renderContext.cell.value.toString().trim();
      final none = value.isEmpty || value == '0';
      return text(
        none ? '—' : value,
        color: none ? palette.muted : null,
        weight: renderContext.column.field == 'csLoginId' && !none
            ? FontWeight.w600
            : null,
      );
    }

    Widget logTypeRenderer(TrinaColumnRendererContext renderContext) => Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: palette.border),
        ),
        child: Text(
          renderContext.cell.value.toString(),
          style: TextStyle(
            color: palette.subText,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );

    // The description with a small tile that tells the kind of action.
    Widget descriptionRenderer(TrinaColumnRendererContext renderContext) {
      final type =
          int.tryParse(renderContext.row.cells['logType']?.value ?? '') ?? -1;
      final (icon, color) = _logTypeLook(palette, type);
      return Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: color.withValues(alpha: palette.isDark ? 0.14 : 0.12),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(icon, size: 15, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: text(
              renderContext.cell.value.toString(),
              weight: FontWeight.w500,
            ),
          ),
        ],
      );
    }

    TrinaColumn column(
      String title,
      String field,
      double width, {
      TrinaColumnRenderer? renderer,
    }) => TrinaColumn(
      title: title,
      field: field,
      type: TrinaColumnType.text(),
      width: width,
      readOnly: true,
      renderer: renderer,
    );

    final List<TrinaColumn> columns = [
      column('Cs Login Id', 'csLoginId', wLoginId, renderer: idRenderer),
      column('Online Login Id', 'onlineLoginId', wOnlineId),
      column('Log Time', 'logTime', wLogTime),
      column('Approval Id', 'approvalId', wApprovalId, renderer: idRenderer),
      column('Log Type', 'logType', wLogType, renderer: logTypeRenderer),
      column(
        'Descriptions',
        'descriptions',
        wDescriptions,
        renderer: descriptionRenderer,
      ),
    ];

    final List<TrinaRow> rows = logs.map((log) {
      return TrinaRow(
        cells: {
          'csLoginId': TrinaCell(value: log.csLoginId),
          'onlineLoginId': TrinaCell(value: log.onlineLoginId),
          'logTime': TrinaCell(
            value: AppDateFormatter.toDayMonthYearTime(log.logTime),
          ),
          'approvalId': TrinaCell(value: log.approvalId),
          'logType': TrinaCell(value: log.logType.toString()),
          'descriptions': TrinaCell(value: log.description),
        },
      );
    }).toList();

    return AppDataGrid(
      key: ValueKey('cs-logs-${maxWidth.floor()}-${identityHashCode(logs)}'),
      columns: columns,
      rows: rows,
      activatedColor: palette.accent.withValues(
        alpha: palette.isDark ? 0.24 : 0.16,
      ),
    );
  }
}

/// Icon and color for a log type (see [CsLogType.names]).
(IconData, Color) _logTypeLook(AppPalette palette, int type) => switch (type) {
  0 => (Icons.block_rounded, palette.error),
  1 => (Icons.login_rounded, palette.success),
  2 => (Icons.logout_rounded, palette.muted),
  3 || 6 => (Icons.add_rounded, palette.success),
  4 || 7 => (Icons.edit_outlined, palette.warning),
  5 || 8 => (Icons.delete_outline_rounded, palette.error),
  9 => (Icons.check_rounded, palette.success),
  10 => (Icons.close_rounded, palette.error),
  11 || 12 || 13 => (Icons.lock_reset_rounded, const Color(0xFF818CF8)),
  15 || 16 => (Icons.link_rounded, palette.accent),
  19 || 20 => (Icons.link_off_rounded, palette.accent),
  14 || 17 || 18 || 21 || 22 => (Icons.mail_outline_rounded, palette.accent),
  _ => (Icons.help_outline_rounded, palette.muted),
};
