import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/forgot_email_request.dart';

part 'send_email_event.freezed.dart';

@freezed
sealed class SendEmailForgotEvent with _$SendEmailForgotEvent {
  const factory SendEmailForgotEvent.fetch() = FetchSendEmailData;
  const factory SendEmailForgotEvent.clearPending() = ClearPendingRequests;
  const factory SendEmailForgotEvent.send(ForgotEmailRequest request) =
      SendForgotEmail;
}
