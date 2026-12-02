import 'package:el_csadmin/core/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trina_grid/trina_grid.dart';
import '../../../../../core/theme/src/app_colors.dart';
import '../../../../../core/utils/app_date_formatter.dart';
import '../../../../../shared/widgets/app_data_grid.dart';
import '../../domain/entities/cs_log.dart';
import '../bloc/cs_logs_bloc.dart';
import '../bloc/cs_logs_event.dart';
import '../bloc/cs_logs_state.dart';

class CsLogsTableWidget extends StatelessWidget {
  const CsLogsTableWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).extension<ThemeColors>()?.appContainerBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Theme.of(context).brightness == Brightness.dark
              ? AppColors.separatorDark
              : AppColors.separatorLight,
        ),
      ),
      child: BlocBuilder<CsLogsBloc, CsLogsState>(
        buildWhen: (previous, current) =>
            previous.status != current.status || previous.logs != current.logs,
        builder: (context, state) {
          if (state.isLoading || state.status == CsLogsStatus.initial) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryDark),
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
                    style: const TextStyle(color: AppColors.destructiveRedDark),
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
            return const Center(
              child: Text(
                "No Data",
                style: TextStyle(color: AppColors.secondaryTextColorDark),
              ),
            );
          }
          return LayoutBuilder(
            builder: (context, constraints) =>
                _buildLogTable(state.logs, constraints.maxWidth),
          );
        },
      ),
    );
  }

  Widget _buildLogTable(List<CsLog> logs, double maxWidth) {
    double wLoginId = maxWidth * 0.14;
    double wOnlineId = maxWidth * 0.14;
    double wLogTime = maxWidth * 0.18;
    double wApprovalId = maxWidth * 0.12;
    double wLogType = maxWidth * 0.10;

    double wDescriptions =
        maxWidth -
        (wLoginId + wOnlineId + wLogTime + wApprovalId + wLogType) -
        5;

    TrinaColumn column(String title, String field, double width) => TrinaColumn(
      title: title,
      field: field,
      type: TrinaColumnType.text(),
      width: width,
      readOnly: true,
    );

    final List<TrinaColumn> columns = [
      column('Cs Login Id', 'csLoginId', wLoginId),
      column('Online Login Id', 'onlineLoginId', wOnlineId),
      column('Log Time', 'logTime', wLogTime),
      column('Approval Id', 'approvalId', wApprovalId),
      column('Log Type', 'logType', wLogType),
      column('Descriptions', 'descriptions', wDescriptions),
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
    );
  }
}
