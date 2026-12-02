import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/cs_log_query.dart';
import '../../domain/usecases/get_cs_logs_usecase.dart';
import 'cs_logs_event.dart';
import 'cs_logs_state.dart';

class CsLogsBloc extends Bloc<CsLogsEvent, CsLogsState> {
  CsLogsBloc({
    required GetCsLogsUseCase getLogs,
    required GetCsLoginSuggestionsUseCase getSuggestions,
  }) : _getLogs = getLogs,
       _getSuggestions = getSuggestions,
       super(const CsLogsState()) {
    on<FetchCsLogsEvent>(_onFetch);
    on<SearchCsLogs>((event, emit) {
      emit(state.copyWith(filter: event.filter));
      add(const FetchCsLogsEvent(page: 1));
    });
    on<LoadCsLoginSuggestions>(_onLoadSuggestions);
    on<ChangeCsLogsPage>((event, emit) {
      if (event.page < 1 || event.page == state.page) return;
      if (state.totalPages > 0 && event.page > state.totalPages) return;
      add(FetchCsLogsEvent(page: event.page));
    });
    on<ChangeCsLogsPageSize>((event, emit) {
      final newTotalPages = (state.totalItems / event.pageSize).ceil();
      var page = state.page;
      if (page > newTotalPages) page = newTotalPages;
      if (page < 1) page = 1;
      add(FetchCsLogsEvent(page: page, pageSize: event.pageSize));
    });
  }

  final GetCsLogsUseCase _getLogs;
  final GetCsLoginSuggestionsUseCase _getSuggestions;

  int _latestFetch = 0;

  Future<void> _onFetch(
    FetchCsLogsEvent event,
    Emitter<CsLogsState> emit,
  ) async {
    final page = event.page ?? state.page;
    final pageSize = event.pageSize ?? state.pageSize;
    final fetchId = ++_latestFetch;

    emit(state.copyWith(status: CsLogsStatus.loading, errorMessage: ''));
    final result = await _getLogs(
      CsLogQuery(filter: state.filter, page: page, size: pageSize),
    );
    if (fetchId != _latestFetch) return;

    result.fold(
      (error) => emit(
        state.copyWith(
          status: CsLogsStatus.failure,
          logs: const [],
          errorMessage: error,
        ),
      ),
      (result) => emit(
        state.copyWith(
          status: CsLogsStatus.success,
          logs: result.items,
          page: result.currentPage < 1 ? 1 : result.currentPage,
          pageSize: pageSize,
          totalItems: result.totalItems,
          totalPages: result.totalPages,
        ),
      ),
    );
  }

  Future<void> _onLoadSuggestions(
    LoadCsLoginSuggestions event,
    Emitter<CsLogsState> emit,
  ) async {
    final result = await _getSuggestions();
    result.fold(
      (_) {},
      (suggestions) => emit(state.copyWith(suggestions: suggestions)),
    );
  }
}
