import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/entities/paginated_result.dart';
import '../../domain/entities/approval_query.dart';
import '../../domain/entities/approval_request.dart';
import '../../domain/usecases/approval_usecases.dart';
import 'approval_event.dart';
import 'approval_state.dart';

class ApprovalScreenBloc
    extends Bloc<ApprovalScreenEvent, ApprovalScreenState> {
  ApprovalScreenBloc({
    required GetApprovalsUseCase getApprovals,
    required GetApprovalSuggestionsUseCase getSuggestions,
    required UpdateApprovalStatusUseCase updateApprovalStatus,
  }) : _getApprovals = getApprovals,
       _getSuggestions = getSuggestions,
       _updateApprovalStatus = updateApprovalStatus,
       super(const ApprovalScreenState()) {
    on<FetchApprovals>(_onFetchApprovals);
    on<LoadApprovalSuggestions>(_onLoadSuggestions);
    on<ApplyApprovalFilters>((event, emit) {
      emit(
        state.copyWith(
          query: event.query?.trim() ?? state.query,
          actionFilter: event.actionType ?? state.actionFilter,
          statusFilter: event.status ?? state.statusFilter,
        ),
      );
      add(const FetchApprovals(page: 1));
    });
    on<ChangeApprovalPage>((event, emit) {
      if (event.page < 1 || event.page == state.page) return;
      if (state.totalPages > 0 && event.page > state.totalPages) return;
      add(FetchApprovals(page: event.page));
    });
    on<ChangeApprovalPageSize>((event, emit) {
      final newTotalPages = (state.totalItems / event.pageSize).ceil();
      var page = state.page;
      if (page > newTotalPages) page = newTotalPages;
      if (page < 1) page = 1;
      add(FetchApprovals(page: page, pageSize: event.pageSize));
    });
    on<ApproveApproval>(
      (event, emit) => _onDecision(event.request, ApprovalAction.approve, emit),
    );
    on<RejectApproval>(
      (event, emit) => _onDecision(event.request, ApprovalAction.reject, emit),
    );
  }

  final GetApprovalsUseCase _getApprovals;
  final GetApprovalSuggestionsUseCase _getSuggestions;
  final UpdateApprovalStatusUseCase _updateApprovalStatus;
  int _latestFetch = 0;

  Future<Either<String, PaginatedResult<ApprovalRequest>>> _load(
    int page,
    int pageSize,
  ) => _getApprovals(
    ApprovalQuery.fromSearch(
      state.query,
      page: page,
      size: pageSize,
      actionType: state.actionFilter,
      status: state.statusFilter,
    ),
  );

  bool _isPastLastPage(PaginatedResult<ApprovalRequest> result, int page) =>
      result.items.isEmpty && result.totalPages > 0 && page > result.totalPages;

  ApprovalScreenState _withResult(
    PaginatedResult<ApprovalRequest> result,
    int pageSize,
  ) => state.copyWith(
    status: ApprovalStatus.success,
    items: result.items,
    page: result.currentPage < 1 ? 1 : result.currentPage,
    pageSize: pageSize,
    totalItems: result.totalItems,
    totalPages: result.totalPages,
    errorMessage: '',
  );

  Future<void> _onFetchApprovals(
    FetchApprovals event,
    Emitter<ApprovalScreenState> emit,
  ) async {
    final page = event.page ?? state.page;
    final pageSize = event.pageSize ?? state.pageSize;
    final fetchId = ++_latestFetch;

    if (!event.silent) {
      emit(state.copyWith(status: ApprovalStatus.loading, errorMessage: ''));
    }
    final result = await _load(page, pageSize);
    if (fetchId != _latestFetch) return;

    result.fold(
      (error) {
        if (event.silent) return;
        emit(
          state.copyWith(
            status: ApprovalStatus.failure,
            items: const [],
            errorMessage: error,
          ),
        );
      },
      (result) {
        if (_isPastLastPage(result, page)) {
          add(
            FetchApprovals(
              page: result.totalPages,
              pageSize: pageSize,
              silent: event.silent,
            ),
          );
          return;
        }
        emit(_withResult(result, pageSize));
      },
    );
  }

  Future<void> _onLoadSuggestions(
    LoadApprovalSuggestions event,
    Emitter<ApprovalScreenState> emit,
  ) async {
    final result = await _getSuggestions();
    result.fold(
      (_) {},
      (suggestions) => emit(state.copyWith(suggestions: suggestions)),
    );
  }

  Future<void> _onDecision(
    ApprovalRequest request,
    ApprovalAction action,
    Emitter<ApprovalScreenState> emit,
  ) async {
    if (state.isActionInProgress) return;
    emit(
      state.copyWith(
        action: action,
        actionStatus: ApprovalActionStatus.inProgress,
        actionTarget: request.loginId,
        actionMessage: '',
        refreshFailed: false,
      ),
    );

    final saved = await _updateApprovalStatus(
      request,
      approve: action == ApprovalAction.approve,
    );
    final error = saved.fold((error) => error, (_) => null);

    final page = state.page;
    final pageSize = state.pageSize;
    final fetchId = ++_latestFetch;
    final refreshed = await _load(page, pageSize);
    final actionStatus = error == null
        ? ApprovalActionStatus.success
        : ApprovalActionStatus.failure;
    final actionMessage = error ?? '';

    if (fetchId != _latestFetch) {
      // A newer load will show the list; only a failure must stay undecided.
      emit(
        state.copyWith(
          actionStatus: actionStatus,
          actionMessage: actionMessage,
          refreshFailed: error != null,
        ),
      );
      return;
    }

    refreshed.fold(
      (_) => emit(
        state.copyWith(
          actionStatus: actionStatus,
          actionMessage: actionMessage,
          refreshFailed: true,
        ),
      ),
      (result) {
        if (_isPastLastPage(result, page)) {
          emit(
            state.copyWith(
              actionStatus: actionStatus,
              actionMessage: actionMessage,
            ),
          );
          add(FetchApprovals(page: result.totalPages, pageSize: pageSize));
          return;
        }
        emit(
          _withResult(
            result,
            pageSize,
          ).copyWith(actionStatus: actionStatus, actionMessage: actionMessage),
        );
      },
    );
  }
}
