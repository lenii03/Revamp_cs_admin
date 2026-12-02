import 'package:dartz/dartz.dart';

import '../entities/forgot_email_request.dart';

abstract class SendEmailRepository {
  /// Newest first.
  Future<Either<String, List<ForgotEmailRequest>>> fetchRequests();

  Future<Either<String, Unit>> enqueue(ForgotEmailRequest request);

  /// The server accepted the reset, which also emails the customer.
  Future<Either<String, Unit>> markEmailSent(String requestKey);

  Future<Either<String, List<ForgotEmailRequest>>> clearPending();

  Future<Either<String, List<ForgotEmailRequest>>> sendEmail(
    ForgotEmailRequest request,
  );
}
