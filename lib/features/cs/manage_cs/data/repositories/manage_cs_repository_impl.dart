import 'package:dartz/dartz.dart';
import '../../../../../core/entities/paginated_result.dart';
import '../../domain/entities/cs_user_suggestion.dart';
import '../../domain/entities/manage_cs_params.dart';
import '../../domain/entities/manage_cs_user.dart';
import '../../domain/repositories/manage_cs_repository.dart';
import '../datasources/manage_cs_local_data_source.dart';
import '../datasources/manage_cs_remote_data_source.dart';

class ManageCsRepositoryImpl implements ManageCsRepository {
  const ManageCsRepositoryImpl(this._remoteDataSource, this._localDataSource);

  static const _missingSessionMessage =
      'The active CS Login ID was not found. Please log in again.';

  final ManageCsRemoteDataSource _remoteDataSource;
  final ManageCsLocalDataSource _localDataSource;

  @override
  Future<Either<String, PaginatedResult<ManageCsUser>>> fetchUsers(
    CsUserQuery query,
  ) async {
    try {
      final result = await _remoteDataSource.fetchUsers(query);
      return Right(
        PaginatedResult(
          items: result.items.map((user) => user.toEntity()).toList(),
          currentPage: result.currentPage,
          perPage: result.perPage,
          totalItems: result.totalItems,
          totalPages: result.totalPages,
        ),
      );
    } catch (error) {
      return Left(_errorMessage(error));
    }
  }

  @override
  Future<Either<String, List<CsUserSuggestion>>> fetchSuggestions() async {
    try {
      final suggestions = await _remoteDataSource.fetchSuggestions();
      return Right(suggestions.map((item) => item.toEntity()).toList());
    } catch (error) {
      return Left(_errorMessage(error));
    }
  }

  @override
  Future<Either<String, void>> addUser(CreateCsUserParams params) =>
      _runWithActiveUser(
        (loginId) => _remoteDataSource.addUser(
          params,
          password: _localDataSource.activePassword,
          createdBy: loginId,
        ),
      );

  @override
  Future<Either<String, void>> editUser(UpdateCsUserParams params) =>
      _runWithActiveUser(
        (loginId) => _remoteDataSource.editUser(params, modifiedBy: loginId),
      );

  @override
  Future<Either<String, void>> deleteUser(String loginId) =>
      _runWithActiveUser(
        (activeLoginId) => _remoteDataSource.deleteUser(
          loginId: loginId,
          deletedBy: activeLoginId,
        ),
      );

  @override
  Future<Either<String, void>> resetPassword(ResetCsPasswordParams params) =>
      _runWithActiveUser(
        (loginId) =>
            _remoteDataSource.resetPassword(params, modifiedBy: loginId),
      );

  Future<Either<String, void>> _runWithActiveUser(
    Future<void> Function(String activeLoginId) action,
  ) async {
    final activeLoginId = _localDataSource.activeLoginId;
    if (activeLoginId.isEmpty) return const Left(_missingSessionMessage);
    try {
      await action(activeLoginId);
      return const Right(null);
    } catch (error) {
      return Left(_errorMessage(error));
    }
  }

  String _errorMessage(Object error) {
    return error.toString().replaceFirst('Exception: ', '');
  }
}
