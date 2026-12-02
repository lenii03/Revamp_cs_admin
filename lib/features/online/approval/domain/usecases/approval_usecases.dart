import 'package:dartz/dartz.dart';

import '../../../../../core/entities/paginated_result.dart';
import '../entities/approval_linked_account.dart';
import '../entities/approval_query.dart';
import '../entities/approval_request.dart';
import '../entities/approval_suggestion.dart';
import '../repositories/approval_repository.dart';

class GetApprovalsUseCase {
  const GetApprovalsUseCase(this._repository);
  final ApprovalRepository _repository;

  Future<Either<String, PaginatedResult<ApprovalRequest>>> call(
    ApprovalQuery query,
  ) => _repository.fetchApprovals(query);
}

class GetApprovalSuggestionsUseCase {
  const GetApprovalSuggestionsUseCase(this._repository);
  final ApprovalRepository _repository;

  Future<Either<String, List<ApprovalSuggestion>>> call() =>
      _repository.fetchSuggestions();
}

class UpdateApprovalStatusUseCase {
  const UpdateApprovalStatusUseCase(this._repository);
  final ApprovalRepository _repository;

  Future<Either<String, String>> call(
    ApprovalRequest request, {
    required bool approve,
  }) => _repository.updateApprovalStatus(request, approve: approve);
}

class GetApprovalLinkedAccountsUseCase {
  const GetApprovalLinkedAccountsUseCase(this._repository);
  final ApprovalRepository _repository;

  Future<Either<String, List<ApprovalLinkedAccount>>> call(String loginId) =>
      _repository.fetchLinkedAccounts(loginId);
}

class GetApprovalNewLinkedAccountsUseCase {
  const GetApprovalNewLinkedAccountsUseCase(this._repository);
  final ApprovalRepository _repository;

  Future<Either<String, List<ApprovalNewLinkedAccount>>> call(int approvalId) =>
      _repository.fetchNewLinkedAccounts(approvalId);
}
