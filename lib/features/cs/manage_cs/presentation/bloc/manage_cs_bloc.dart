import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/manage_cs_params.dart';
import '../../domain/usecases/manage_cs_usecases.dart';
import 'manage_cs_event.dart';
import 'manage_cs_state.dart';

class ManageCsBloc extends Bloc<ManageCsEvent, ManageCsState> {
  ManageCsBloc({
    required GetManageCsUsersUseCase getUsers,
    required GetCsUserSuggestionsUseCase getSuggestions,
    required AddManageCsUserUseCase addUser,
    required EditManageCsUserUseCase editUser,
    required DeleteManageCsUserUseCase deleteUser,
    required ResetManageCsPasswordUseCase resetPassword,
  }) : _getUsers = getUsers,
       _getSuggestions = getSuggestions,
       _addUser = addUser,
       _editUser = editUser,
       _deleteUser = deleteUser,
       _resetPassword = resetPassword,
       super(const ManageCsState()) {
    on<FetchCsList>(_onFetchUsers);
    on<LoadCsSuggestions>(_onLoadSuggestions);
    on<SearchCsUser>(_onSearchUsers);
    on<ChangeCsPage>(_onChangePage);
    on<ChangeCsPageSize>(_onChangePageSize);
    on<AddCsUser>(
      (event, emit) => _onAction(
        emit,
        ManageCsAction.add,
        target: event.params.loginId,
        run: () => _addUser(event.params),
        refreshSuggestions: true,
      ),
    );
    on<EditCsUser>(
      (event, emit) => _onAction(
        emit,
        ManageCsAction.edit,
        target: event.params.loginId,
        run: () => _editUser(event.params),
        refreshSuggestions: true,
      ),
    );
    on<DeleteCsUser>(
      (event, emit) => _onAction(
        emit,
        ManageCsAction.delete,
        target: event.loginId,
        run: () => _deleteUser(event.loginId),
        refreshSuggestions: true,
      ),
    );
    on<ResetPasswordCsUser>(
      (event, emit) => _onAction(
        emit,
        ManageCsAction.resetPassword,
        target: event.params.loginId,
        run: () => _resetPassword(event.params),
      ),
    );
  }

  final GetManageCsUsersUseCase _getUsers;
  final GetCsUserSuggestionsUseCase _getSuggestions;
  final AddManageCsUserUseCase _addUser;
  final EditManageCsUserUseCase _editUser;
  final DeleteManageCsUserUseCase _deleteUser;
  final ResetManageCsPasswordUseCase _resetPassword;

  int _latestFetch = 0;

  Future<void> _onFetchUsers(
    FetchCsList event,
    Emitter<ManageCsState> emit,
  ) async {
    final page = event.page ?? state.page;
    final pageSize = event.pageSize ?? state.pageSize;
    final fetchId = ++_latestFetch;

    emit(state.copyWith(status: ManageCsStatus.loading, errorMessage: ''));
    final result = await _getUsers(
      CsUserQuery.fromSearch(state.query, page: page, size: pageSize),
    );
    if (fetchId != _latestFetch) return;

    result.fold(
      (error) => emit(
        state.copyWith(
          status: ManageCsStatus.failure,
          csUsers: const [],
          errorMessage: error,
        ),
      ),
      (result) {
        // The last row of the last page was deleted: show the new last page.
        if (result.items.isEmpty &&
            result.totalPages > 0 &&
            page > result.totalPages) {
          add(FetchCsList(page: result.totalPages, pageSize: pageSize));
          return;
        }
        emit(
          state.copyWith(
            status: ManageCsStatus.success,
            csUsers: result.items,
            page: result.currentPage < 1 ? 1 : result.currentPage,
            pageSize: pageSize,
            totalItems: result.totalItems,
            totalPages: result.totalPages,
            errorMessage: '',
          ),
        );
      },
    );
  }

  Future<void> _onLoadSuggestions(
    LoadCsSuggestions event,
    Emitter<ManageCsState> emit,
  ) async {
    final result = await _getSuggestions();
    result.fold(
      (_) {},
      (suggestions) => emit(state.copyWith(suggestions: suggestions)),
    );
  }

  void _onSearchUsers(SearchCsUser event, Emitter<ManageCsState> emit) {
    emit(state.copyWith(query: event.query.trim()));
    add(const FetchCsList(page: 1));
  }

  void _onChangePage(ChangeCsPage event, Emitter<ManageCsState> emit) {
    if (event.page < 1 || event.page == state.page) return;
    if (state.totalPages > 0 && event.page > state.totalPages) return;
    add(FetchCsList(page: event.page));
  }

  void _onChangePageSize(
    ChangeCsPageSize event,
    Emitter<ManageCsState> emit,
  ) {
    final newTotalPages = (state.totalItems / event.pageSize).ceil();
    var page = state.page;
    if (page > newTotalPages) page = newTotalPages;
    if (page < 1) page = 1;
    add(FetchCsList(page: page, pageSize: event.pageSize));
  }

  Future<void> _onAction(
    Emitter<ManageCsState> emit,
    ManageCsAction action, {
    required String target,
    required Future<Either<String, void>> Function() run,
    bool refreshSuggestions = false,
  }) async {
    if (state.isActionInProgress) return;
    emit(
      state.copyWith(
        action: action,
        actionStatus: ManageCsActionStatus.inProgress,
        actionTarget: target,
        actionError: '',
      ),
    );

    final result = await run();
    result.fold(
      (error) => emit(
        state.copyWith(
          actionStatus: ManageCsActionStatus.failure,
          actionError: error,
        ),
      ),
      (_) {
        emit(state.copyWith(actionStatus: ManageCsActionStatus.success));
        add(const FetchCsList());
        if (refreshSuggestions) add(const LoadCsSuggestions());
      },
    );
  }
}
