import 'package:dartz/dartz.dart';
import '../../../../../core/entities/paginated_result.dart';
import '../../domain/entities/cs_log.dart';
import '../../domain/entities/cs_log_query.dart';
import '../../domain/entities/cs_login_suggestion.dart';
import '../../domain/repositories/cs_logs_repository.dart';
import '../datasources/cs_logs_remote_data_source.dart';

class CsLogsRepositoryImpl implements CsLogsRepository {
  const CsLogsRepositoryImpl(this._remoteDataSource);
  final CsLogsRemoteDataSource _remoteDataSource;

  @override
  Future<Either<String, PaginatedResult<CsLog>>> fetchLogs(
    CsLogQuery query,
  ) async {
    try {
      final result = await _remoteDataSource.fetchLogs(query);
      return Right(
        PaginatedResult(
          items: result.items.map((log) => log.toEntity()).toList(),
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
  Future<Either<String, List<CsLoginSuggestion>>>
  fetchCsLoginSuggestions() async {
    try {
      final suggestions = await _remoteDataSource.fetchCsLoginSuggestions();
      return Right(suggestions.map((item) => item.toEntity()).toList());
    } catch (error) {
      return Left(_errorMessage(error));
    }
  }

  String _errorMessage(Object error) =>
      error.toString().replaceFirst('Exception: ', '');
}
