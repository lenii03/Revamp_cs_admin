import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/cs_log.dart';
import '../../domain/entities/cs_log_query.dart';
import '../../domain/entities/cs_login_suggestion.dart';

part 'cs_logs_state.freezed.dart';

enum CsLogsStatus { initial, loading, success, failure }

@freezed
abstract class CsLogsState with _$CsLogsState {
  const factory CsLogsState({
    @Default(CsLogsStatus.initial) CsLogsStatus status,
    @Default(<CsLog>[]) List<CsLog> logs,
    @Default(<CsLoginSuggestion>[]) List<CsLoginSuggestion> suggestions,
    @Default(CsLogFilter()) CsLogFilter filter,
    @Default(1) int page,
    @Default(30) int pageSize,
    @Default(0) int totalItems,
    @Default(0) int totalPages,
    @Default('') String errorMessage,
  }) = _CsLogsState;

  const CsLogsState._();

  bool get isLoading => status == CsLogsStatus.loading;
  bool get hasError => status == CsLogsStatus.failure;
}
