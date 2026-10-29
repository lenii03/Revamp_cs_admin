import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/cs_log_query.dart';

part 'cs_logs_event.freezed.dart';

@freezed
abstract class CsLogsEvent with _$CsLogsEvent {
  const factory CsLogsEvent.fetchCsLogs({int? page, int? pageSize}) =
      FetchCsLogsEvent;

  const factory CsLogsEvent.searchCsLogs(CsLogFilter filter) = SearchCsLogs;

  const factory CsLogsEvent.loadCsLoginSuggestions() = LoadCsLoginSuggestions;

  const factory CsLogsEvent.changeCsLogsPage(int page) = ChangeCsLogsPage;

  const factory CsLogsEvent.changeCsLogsPageSize(int pageSize) =
      ChangeCsLogsPageSize;
}
