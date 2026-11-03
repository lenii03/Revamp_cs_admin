import 'package:dartz/dartz.dart';
import 'package:el_csadmin/data/local/session_service.dart';

import '../../../../../core/entities/paginated_result.dart';
import '../../domain/entities/approval_linked_account.dart';
import '../../domain/entities/approval_query.dart';
import '../../domain/entities/approval_request.dart';
import '../../domain/entities/approval_suggestion.dart';
import '../../domain/repositories/approval_repository.dart';
import '../datasources/approval_remote_data_source.dart';

class ApprovalRepositoryImpl implements ApprovalRepository {
  const ApprovalRepositoryImpl(this._remoteDataSource, this._sessionService);
  final ApprovalRemoteDataSource _remoteDataSource;
  final SessionService _sessionService;

  @override
  Future<Either<String, PaginatedResult<ApprovalRequest>>> fetchApprovals(
    ApprovalQuery query,
  ) => _guard(() async {
    final result = await _remoteDataSource.fetchApprovals(query);
    return PaginatedResult(
      items: result.items.map((item) => item.toEntity()).toList(),
      currentPage: result.currentPage,
      perPage: result.perPage,
      totalItems: result.totalItems,
      totalPages: result.totalPages,
    );
  });

  @override
  Future<Either<String, List<ApprovalSuggestion>>> fetchSuggestions() =>
      _guard(() async {
        final items = await _remoteDataSource.fetchSuggestions();
        return items.map((item) => item.toEntity()).toList();
      });

  @override
  Future<Either<String, String>> updateApprovalStatus(
    ApprovalRequest request, {
    required bool approve,
  }) async {
    final approvedBy = _sessionService.read(SessionKey.loginId);
    if (approvedBy.isEmpty) {
      return const Left(
        'The active CS Login ID was not found. Please log in again.',
      );
    }
    return _guard(() async {
      await _remoteDataSource.updateApprovalStatus({
        'ApprovalId': request.approvalId,
        'ApprovedBy': approvedBy,
        'Status': approve ? 2 : 0,
        'LoginId': request.loginId,
        'Email': request.email,
        'ActionType': request.actionType,
      });
      return 'Approval status updated successfully';
    });
  }

  @override
  Future<Either<String, List<ApprovalLinkedAccount>>> fetchLinkedAccounts(
    String loginId,
  ) => _guard(() async {
    final items = await _remoteDataSource.fetchLinkedAccounts(loginId);
    return items.map((item) => item.toEntity()).toList();
  });

  @override
  Future<Either<String, List<ApprovalNewLinkedAccount>>> fetchNewLinkedAccounts(
    int approvalId,
  ) => _guard(() async {
    final items = await _remoteDataSource.fetchNewLinkedAccounts(approvalId);
    return items.map((item) => item.toEntity()).toList();
  });

  Future<Either<String, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } catch (error) {
      return Left(error.toString().replaceFirst('Exception: ', ''));
    }
  }
}
