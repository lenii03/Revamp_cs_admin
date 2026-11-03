import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/opening_account.dart';
import '../../domain/usecases/approve_opening_usecases.dart';
import 'approve_opening_event.dart';
import 'approve_opening_state.dart';

class ApproveOpeningBloc
    extends Bloc<ApproveOpeningEvent, ApproveOpeningState> {
  ApproveOpeningBloc({required SendOpeningAccountEmailUseCase sendEmail})
    : _sendEmail = sendEmail,
      super(const ApproveOpeningState()) {
    on<AddToStaging>((event, emit) {
      if (state.isSending || state.isStaged(event.account)) return;
      emit(state.copyWith(staged: [...state.staged, event.account]));
    });
    on<RemoveSelectedAccount>((event, emit) {
      final selected = state.selected;
      if (state.isSending || selected == null) return;
      emit(
        state.copyWith(
          staged: _without(state.staged, [selected]),
          selected: null,
        ),
      );
    });
    on<ClearStaging>((event, emit) {
      if (state.isSending) return;
      emit(state.copyWith(staged: const [], selected: null));
    });
    on<SelectStagedAccount>((event, emit) {
      if (state.isSending) return;
      emit(state.copyWith(selected: event.account));
    });
    on<SendEmailToSelected>(_onSendSelected);
    on<SendEmailToAll>(_onSendToAll);
  }

  /// The old app also sends at most this many per process.
  static const maxEmailsPerSend = 10;

  final SendOpeningAccountEmailUseCase _sendEmail;

  List<OpeningAccount> _without(
    List<OpeningAccount> accounts,
    List<OpeningAccount> removed,
  ) => accounts
      .where((item) => !removed.any((other) => other.isSameAccount(item)))
      .toList();

  void _emitDone(
    Emitter<ApproveOpeningState> emit, {
    required List<OpeningAccount> staged,
    required OpeningAccount? selected,
    required String notice,
    required bool isError,
  }) {
    emit(
      state.copyWith(
        staged: staged,
        selected: selected,
        isSending: false,
        notice: notice,
        noticeIsError: isError,
        noticeId: state.noticeId + 1,
      ),
    );
  }

  Future<void> _onSendSelected(
    SendEmailToSelected event,
    Emitter<ApproveOpeningState> emit,
  ) async {
    final account = state.selected;
    if (state.isSending || account == null) return;
    emit(state.copyWith(isSending: true));

    final result = await _sendEmail(account);
    result.fold(
      (error) => _emitDone(
        emit,
        staged: state.staged,
        selected: account,
        notice: 'Sending email Failed \n $error',
        isError: true,
      ),
      (_) => _emitDone(
        emit,
        staged: _without(state.staged, [account]),
        selected: null,
        notice: 'Sending email success',
        isError: false,
      ),
    );
  }

  Future<void> _onSendToAll(
    SendEmailToAll event,
    Emitter<ApproveOpeningState> emit,
  ) async {
    if (state.isSending || state.staged.isEmpty) return;
    emit(state.copyWith(isSending: true));

    final sent = <OpeningAccount>[];
    final errors = <String>[];
    for (final account in state.staged.take(maxEmailsPerSend)) {
      final result = await _sendEmail(account);
      result.fold(
        (error) => errors.add(
          'Sending email with AccountId : ${account.custId} - LoginId : ${account.loginId} Failed \n $error',
        ),
        (_) => sent.add(account),
      );
    }

    final selected = state.selected;
    _emitDone(
      emit,
      staged: _without(state.staged, sent),
      selected: selected != null && sent.any(selected.isSameAccount)
          ? null
          : selected,
      notice: [
        if (sent.isNotEmpty)
          'If an email has been deleted from the table, then the email was successfully sent',
        ...errors,
      ].join('\n\n'),
      isError: errors.isNotEmpty,
    );
  }
}
