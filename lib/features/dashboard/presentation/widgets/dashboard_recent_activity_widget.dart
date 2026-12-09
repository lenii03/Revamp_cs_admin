import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'dashboard_palette.dart';
import '../../../../injector.dart';
import '../../../cs/cs_logs/presentation/bloc/cs_logs_bloc.dart';
import '../../../cs/cs_logs/presentation/bloc/cs_logs_event.dart';
import '../../../cs/cs_logs/presentation/bloc/cs_logs_state.dart';

class DashboardRecentActivityWidget extends StatelessWidget {
  const DashboardRecentActivityWidget({super.key});

  static const List<String> _monthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  ({String date, String time}) _formatLogTime(String serverLogTime) {
    final parsed = DateTime.tryParse(serverLogTime.trim());
    if (parsed == null) {
      return (
        date: serverLogTime.trim().isEmpty ? '-' : serverLogTime.trim(),
        time: '',
      );
    }

    final day = parsed.day.toString().padLeft(2, '0');
    final hour = parsed.hour.toString().padLeft(2, '0');
    final minute = parsed.minute.toString().padLeft(2, '0');
    return (
      date: '$day ${_monthNames[parsed.month - 1]} ${parsed.year}',
      time: '$hour:$minute',
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = DashboardPalette.of(context);

    return BlocProvider(
      create: (context) =>
          locator<CsLogsBloc>()
            ..add(const FetchCsLogsEvent(page: 1, pageSize: 30)),
      child: Container(
        width: double.infinity,
        decoration: palette.panel(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const DashboardPanelHeader(title: "Recent CS Activity"),
            Expanded(
              child: BlocBuilder<CsLogsBloc, CsLogsState>(
                builder: (context, state) {
                  if (state.isLoading && state.logs.isEmpty) {
                    return Center(
                      child: CircularProgressIndicator(
                        color: palette.accent,
                        strokeWidth: 2.5,
                      ),
                    );
                  } else if (state.hasError && state.logs.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Failed to load logs:\n${state.errorMessage}',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: palette.error),
                        ),
                      ),
                    );
                  } else {
                    final logs = [...state.logs]
                      ..sort((a, b) {
                        final aTime = DateTime.tryParse(a.logTime);
                        final bTime = DateTime.tryParse(b.logTime);
                        if (aTime == null && bTime == null) return 0;
                        if (aTime == null) return 1;
                        if (bTime == null) return -1;
                        return bTime.compareTo(aTime);
                      });
                    final recentLogs = logs.take(5).toList();

                    if (recentLogs.isEmpty) {
                      return Center(
                        child: Text(
                          "No CS activity yet",
                          style: TextStyle(
                            color: palette.subText,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      );
                    }

                    return ListView.separated(
                      padding: EdgeInsets.zero,
                      itemCount: recentLogs.length,
                      separatorBuilder: (context, index) =>
                          Divider(color: palette.border, height: 1),
                      itemBuilder: (context, index) {
                        final logData = recentLogs[index];
                        final formattedTime = _formatLogTime(logData.logTime);

                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: palette.avatar,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.person_outline_rounded,
                                  color: palette.subText,
                                  size: 19,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      logData.csLoginId,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: palette.text,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      logData.description,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: palette.subText,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Tooltip(
                                message: 'Server time: ${logData.logTime}',
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      formattedTime.date,
                                      style: TextStyle(
                                        color: palette.subText,
                                        fontSize: 11,
                                      ),
                                    ),
                                    if (formattedTime.time.isNotEmpty) ...[
                                      const SizedBox(height: 3),
                                      Text(
                                        formattedTime.time,
                                        style: TextStyle(
                                          color: palette.accent,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
