import 'package:dartz/dartz.dart';
import 'package:el_csadmin/data/local/session_service.dart';

import '../../../../../core/entities/paginated_result.dart';
import '../../domain/entities/opening_account.dart';
import '../../domain/entities/opening_account_query.dart';
import '../../domain/entities/opening_account_suggestion.dart';
import '../../domain/repositories/approve_opening_repository.dart';
import '../datasources/approve_opening_remote_data_source.dart';

class ApproveOpeningRepositoryImpl implements ApproveOpeningRepository {
  const ApproveOpeningRepositoryImpl(
    this._remoteDataSource,
    this._sessionService,
  );
  final ApproveOpeningRemoteDataSource _remoteDataSource;
  final SessionService _sessionService;

  @override
  Future<Either<String, PaginatedResult<OpeningAccount>>> fetchAccounts(
    OpeningAccountQuery query,
  ) => _guard(() async {
    final result = await _remoteDataSource.fetchAccounts(query);
    return PaginatedResult(
      items: result.items.map((item) => item.toEntity()).toList(),
      currentPage: result.currentPage,
      perPage: result.perPage,
      totalItems: result.totalItems,
      totalPages: result.totalPages,
    );
  });

  @override
  Future<Either<String, List<OpeningAccountSuggestion>>> fetchSuggestions() =>
      _guard(() async {
        final items = await _remoteDataSource.fetchSuggestions();
        return items.map((item) => item.toEntity()).toList();
      });

  @override
  Future<Either<String, Unit>> sendEmail(OpeningAccount account) async {
    final csLoginId = _sessionService.read(SessionKey.loginId);
    if (csLoginId.isEmpty) {
      return const Left(
        'The active CS Login ID was not found. Please log in again.',
      );
    }
    return _guard(() async {
      await _remoteDataSource.sendEmail({
        'LoginId': account.loginId,
        'CustId': account.custId,
        'CSLoginId': csLoginId,
      });
      return unit;
    });
  }

  Future<Either<String, T>> _guard<T>(Future<T> Function() run) async {
    try {
      return Right(await run());
    } catch (error) {
      return Left(error.toString().replaceFirst('Exception: ', ''));
    }
  }
}
