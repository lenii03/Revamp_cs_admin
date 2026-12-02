import 'package:dartz/dartz.dart';

import '../entities/forgot_email_request.dart';
import '../repositories/send_email_repository.dart';

class GetForgotEmailRequestsUseCase {
  const GetForgotEmailRequestsUseCase(this._repository);
  final SendEmailRepository _repository;

  Future<Either<String, List<ForgotEmailRequest>>> call() =>
      _repository.fetchRequests();
}

class ClearPendingForgotEmailsUseCase {
  const ClearPendingForgotEmailsUseCase(this._repository);
  final SendEmailRepository _repository;

  Future<Either<String, List<ForgotEmailRequest>>> call() =>
      _repository.clearPending();
}

class SendForgotEmailUseCase {
  const SendForgotEmailUseCase(this._repository);
  final SendEmailRepository _repository;

  Future<Either<String, List<ForgotEmailRequest>>> call(
    ForgotEmailRequest request,
  ) => _repository.sendEmail(request);
}
