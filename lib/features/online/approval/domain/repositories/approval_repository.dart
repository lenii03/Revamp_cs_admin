import 'package:dartz/dartz.dart';

import '../../../../../core/entities/paginated_result.dart';
import '../entities/approval_linked_account.dart';
import '../entities/approval_query.dart';
import '../entities/approval_request.dart';
import '../entities/approval_suggestion.dart';

abstract class ApprovalRepository {
  Future<Either<String, PaginatedResult<ApprovalRequest>>> fetchApprovals(
    ApprovalQuery query,
  );

  Future<Either<String, List<ApprovalSuggestion>>> fetchSuggestions();

  Future<Either<String, String>> updateApprovalStatus(
    ApprovalRequest request, {
    required bool approve,
  });

  Future<Either<String, List<ApprovalLinkedAccount>>> fetchLinkedAccounts(
    String loginId,
  );

  Future<Either<String, List<ApprovalNewLinkedAccount>>> fetchNewLinkedAccounts(
    int approvalId,
  );
}
