import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:el_csadmin/data/local/session_service.dart';
import 'package:el_csadmin/features/online/online_id/domain/usecases/online_id_usecases.dart';
import 'package:el_csadmin/features/user_communication/send_email/data/models/send_email_forgot_model.dart';
import 'package:el_csadmin/features/user_communication/send_email/data/repositories/send_email_queue_repository.dart';

import '../../domain/entities/online_user_query.dart';
import 'online_id_event.dart';
import 'online_id_state.dart';

class OnlineIdBloc extends Bloc<OnlineIdEvent, OnlineIdState> {
  final SendEmailQueueRepository queueRepository;
  final GetOnlineIdsUseCase _getOnlineIds;
  final GetOnlineUserSuggestionsUseCase _getSuggestions;
  final SaveOnlineIdUseCase _saveOnlineId;
  final SaveOnlineUserUseCase _saveOnlineUser;
  final DeleteOnlineUserUseCase _deleteOnlineUser;
  final ResetOnlineIdUseCase _resetOnlineId;
  final UpdateOnlineUserStatusUseCase _updateStatus;
  final SendOnlineUserOpeningEmailUseCase _sendOpeningEmail;
  final SessionService _sessionService;
  int _latestFetch = 0;

  OnlineIdBloc({
    required GetOnlineIdsUseCase getOnlineIds,
    required GetOnlineUserSuggestionsUseCase getSuggestions,
    required SaveOnlineIdUseCase saveOnlineId,
    required SaveOnlineUserUseCase saveOnlineUser,
    required DeleteOnlineUserUseCase deleteOnlineUser,
    required ResetOnlineIdUseCase resetOnlineId,
    required UpdateOnlineUserStatusUseCase updateStatus,
    required SendOnlineUserOpeningEmailUseCase sendOpeningEmail,
    required SessionService sessionService,
    required this.queueRepository,
  }) : _getOnlineIds = getOnlineIds,
       _getSuggestions = getSuggestions,
       _saveOnlineId = saveOnlineId,
       _saveOnlineUser = saveOnlineUser,
       _deleteOnlineUser = deleteOnlineUser,
       _resetOnlineId = resetOnlineId,
       _updateStatus = updateStatus,
       _sendOpeningEmail = sendOpeningEmail,
       _sessionService = sessionService,
       super(const OnlineIdState()) {
    on<FetchOnlineIds>(_onFetchOnlineIds);
    on<LoadOnlineUserSuggestions>(_onLoadSuggestions);
    on<SearchOnlineIds>((event, emit) {
      emit(state.copyWith(query: event.query.trim()));
      add(const FetchOnlineIds(page: 1));
    });
    on<ChangeOnlineIdPage>((event, emit) {
      if (event.page < 1 || event.page == state.page) return;
      if (state.totalPages > 0 && event.page > state.totalPages) return;
      add(FetchOnlineIds(page: event.page));
    });
    on<ChangeOnlineIdPageSize>((event, emit) {
      final newTotalPages = (state.totalItems / event.pageSize).ceil();
      var page = state.page;
      if (page > newTotalPages) page = newTotalPages;
      if (page < 1) page = 1;
      add(FetchOnlineIds(page: page, pageSize: event.pageSize));
    });
    on<SelectOnlineId>(
      (event, emit) => emit(state.copyWith(selectedUser: event.selectedUser)),
    );
    on<AddOnlineId>(
      (event, emit) => _onAction(
        emit,
        OnlineIdAction.add,
        target: event.params.loginId,
        run: () => _saveOnlineUser(event.params),
      ),
    );
    on<EditOnlineId>(
      (event, emit) => _onAction(
        emit,
        OnlineIdAction.edit,
        target: event.params.loginId,
        run: () => _saveOnlineUser(event.params),
      ),
    );
    on<DeleteOnlineId>(
      (event, emit) => _onAction(
        emit,
        OnlineIdAction.delete,
        target: event.user.loginId,
        run: () => _deleteOnlineUser(event.user),
      ),
    );
    // Like the old app, link and send email do not reload the list.
    on<LinkOnlineIdAccounts>(
      (event, emit) => _onAction(
        emit,
        OnlineIdAction.link,
        target: event.payload['LoginId']?.toString() ?? '',
        reload: false,
        run: () => _saveOnlineId(event.payload),
      ),
    );
    on<UpdateOnlineIdStatus>(
      (event, emit) => _onAction(
        emit,
        OnlineIdAction.updateStatus,
        target: event.loginId,
        run: () => _updateStatus(event.loginId, event.status),
      ),
    );
    on<SendOpeningAccountEmail>(
      (event, emit) => _onAction(
        emit,
        OnlineIdAction.sendEmail,
        target: event.loginId,
        reload: false,
        run: () => _sendOpeningEmail(event.loginId),
      ),
    );
    on<ResetOnlineId>(
      (event, emit) => _onResetOnlineId(event.loginId, event.resetType, emit),
    );
  }

  Future<void> _onFetchOnlineIds(
    FetchOnlineIds event,
    Emitter<OnlineIdState> emit,
  ) async {
    final page = event.page ?? state.page;
    final pageSize = event.pageSize ?? state.pageSize;
    final fetchId = ++_latestFetch;

    // Like the old table: reloading clears the selected row.
    emit(
      state.copyWith(
        status: OnlineIdStatus.loading,
        selectedUser: null,
        errorMessage: '',
      ),
    );
    final result = await _getOnlineIds(
      OnlineUserQuery.fromSearch(state.query, page: page, size: pageSize),
    );
    if (fetchId != _latestFetch) return;

    result.fold(
      (error) => emit(
        state.copyWith(
          status: OnlineIdStatus.failure,
          users: const [],
          errorMessage: error,
        ),
      ),
      (result) {
        if (result.items.isEmpty &&
            result.totalPages > 0 &&
            page > result.totalPages) {
          add(FetchOnlineIds(page: result.totalPages, pageSize: pageSize));
          return;
        }
        emit(
          state.copyWith(
            status: OnlineIdStatus.success,
            users: result.items,
            page: result.currentPage < 1 ? 1 : result.currentPage,
            pageSize: pageSize,
            totalItems: result.totalItems,
            totalPages: result.totalPages,
          ),
        );
      },
    );
  }

  Future<void> _onLoadSuggestions(
    LoadOnlineUserSuggestions event,
    Emitter<OnlineIdState> emit,
  ) async {
    final result = await _getSuggestions();
    result.fold(
      (_) {},
      (suggestions) => emit(state.copyWith(suggestions: suggestions)),
    );
  }

  void _emitActionError(Emitter<OnlineIdState> emit, String message) {
    emit(
      state.copyWith(
        status: OnlineIdStatus.success,
        actionError: message.replaceAll('Exception: ', ''),
        actionErrorId: state.actionErrorId + 1,
      ),
    );
  }

  Future<void> _onAction(
    Emitter<OnlineIdState> emit,
    OnlineIdAction action, {
    required String target,
    required Future<Either<String, Object>> Function() run,
    bool reload = true,
  }) async {
    if (state.isActionInProgress) return;
    emit(
      state.copyWith(
        action: action,
        actionStatus: OnlineIdActionStatus.inProgress,
        actionTarget: target,
        actionMessage: '',
      ),
    );

    final result = await run();
    result.fold(
      (error) => emit(
        state.copyWith(
          actionStatus: OnlineIdActionStatus.failure,
          actionMessage: error,
        ),
      ),
      (_) {
        emit(state.copyWith(actionStatus: OnlineIdActionStatus.success));
        if (reload) add(const FetchOnlineIds());
      },
    );
  }

  Future<void> _onResetOnlineId(
    String loginId,
    String resetType,
    Emitter<OnlineIdState> emit,
  ) async {
    final selectedUser = state.selectedUser;
    final email = selectedUser?.email ?? '';
    final loginType = selectedUser?.loginType ?? 1;

    emit(state.copyWith(status: OnlineIdStatus.loading));

    try {
      final int actionType = resetType == "password" ? 0 : 1;
      final modifiedBy = _sessionService.read(SessionKey.loginId);
      if (modifiedBy.isEmpty) {
        _emitActionError(
          emit,
          'CS LoginId session was not found. Please log in again.',
        );
        return;
      }
      final now = DateTime.now();
      final requestId = '${now.microsecondsSinceEpoch}-$loginId-$actionType';
      await queueRepository.enqueue(
        SendEmailForgotModel(
          actionType: actionType,
          loginId: loginId,
          email: email.isEmpty ? '-' : email,
          loginType: loginType,
          status: 1,
          requestId: requestId,
          source: 'new',
          createdAt: now.toIso8601String(),
        ),
      );

      final Either<String, String> resetResult = await _resetOnlineId({
        'LoginId': loginId,
        'ModifiedBy': modifiedBy,
        'ActionType': actionType,
        'Email': email,
      });

      final resetError = resetResult.fold((error) => error, (_) => null);
      if (resetError != null) {
        _emitActionError(emit, 'Failed to reset Password/PIN: $resetError');
        return;
      }

      await queueRepository.markAsSentByRequestId(requestId);
      add(const FetchOnlineIds());
    } catch (e) {
      _emitActionError(emit, "Failed to add request to queue: ${e.toString()}");
    }
  }
}
