import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/usecases/send_email_usecases.dart';
import 'send_email_event.dart';
import 'send_email_state.dart';

class SendEmailForgotBloc
    extends Bloc<SendEmailForgotEvent, SendEmailForgotState> {
  SendEmailForgotBloc({
    required GetForgotEmailRequestsUseCase getRequests,
    required ClearPendingForgotEmailsUseCase clearPending,
    required SendForgotEmailUseCase sendEmail,
  }) : _getRequests = getRequests,
       _clearPending = clearPending,
       _sendEmail = sendEmail,
       super(const SendEmailForgotState()) {
    on<FetchSendEmailData>(_onFetch);
    on<ClearPendingRequests>(_onClearPending);
    on<SendForgotEmail>(_onSend);
  }

  final GetForgotEmailRequestsUseCase _getRequests;
  final ClearPendingForgotEmailsUseCase _clearPending;
  final SendForgotEmailUseCase _sendEmail;

  Future<void> _onFetch(
    FetchSendEmailData event,
    Emitter<SendEmailForgotState> emit,
  ) async {
    emit(
      state.copyWith(status: SendEmailForgotStatus.loading, errorMessage: ''),
    );
    final result = await _getRequests();
    result.fold(
      (error) => emit(
        state.copyWith(
          status: SendEmailForgotStatus.failure,
          dataList: const [],
          errorMessage: error,
        ),
      ),
      (items) => emit(
        state.copyWith(status: SendEmailForgotStatus.success, dataList: items),
      ),
    );
  }

  Future<void> _onClearPending(
    ClearPendingRequests event,
    Emitter<SendEmailForgotState> emit,
  ) async {
    if (state.isActionInProgress) return;
    emit(
      state.copyWith(
        action: SendEmailForgotAction.clearPending,
        actionStatus: SendEmailForgotActionStatus.inProgress,
        actionTarget: null,
        actionMessage: '',
      ),
    );
    final result = await _clearPending();
    result.fold(
      (error) => emit(
        state.copyWith(
          actionStatus: SendEmailForgotActionStatus.failure,
          actionMessage: error,
        ),
      ),
      (items) => emit(
        state.copyWith(
          actionStatus: SendEmailForgotActionStatus.success,
          dataList: items,
        ),
      ),
    );
  }

  Future<void> _onSend(
    SendForgotEmail event,
    Emitter<SendEmailForgotState> emit,
  ) async {
    if (state.isActionInProgress || event.request.isSent) return;
    emit(
      state.copyWith(
        action: SendEmailForgotAction.send,
        actionStatus: SendEmailForgotActionStatus.inProgress,
        actionTarget: event.request,
        actionMessage: '',
      ),
    );
    final result = await _sendEmail(event.request);
    result.fold(
      (error) => emit(
        state.copyWith(
          actionStatus: SendEmailForgotActionStatus.failure,
          actionMessage: error,
        ),
      ),
      (items) => emit(
        state.copyWith(
          actionStatus: SendEmailForgotActionStatus.success,
          dataList: items,
        ),
      ),
    );
  }
}
