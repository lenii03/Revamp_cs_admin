import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/forgot_email_request.dart';

part 'send_email_state.freezed.dart';

enum SendEmailForgotStatus { initial, loading, success, failure }

enum SendEmailForgotAction { send, clearPending }

enum SendEmailForgotActionStatus { idle, inProgress, success, failure }

@freezed
abstract class SendEmailForgotState with _$SendEmailForgotState {
  const factory SendEmailForgotState({
    @Default(SendEmailForgotStatus.initial) SendEmailForgotStatus status,
    @Default(<ForgotEmailRequest>[]) List<ForgotEmailRequest> dataList,
    @Default('') String errorMessage,

    SendEmailForgotAction? action,
    @Default(SendEmailForgotActionStatus.idle)
    SendEmailForgotActionStatus actionStatus,
    ForgotEmailRequest? actionTarget,
    @Default('') String actionMessage,
  }) = _SendEmailForgotState;

  const SendEmailForgotState._();

  bool get isLoading => status == SendEmailForgotStatus.loading;
  bool get hasError => status == SendEmailForgotStatus.failure;
  bool get isActionInProgress =>
      actionStatus == SendEmailForgotActionStatus.inProgress;
  int get pendingCount => dataList.where((item) => item.status == 1).length;
}
