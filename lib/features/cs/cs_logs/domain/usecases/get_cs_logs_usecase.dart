import 'package:dartz/dartz.dart';
import '../../../../../core/entities/paginated_result.dart';
import '../entities/cs_log.dart';
import '../entities/cs_log_query.dart';
import '../entities/cs_login_suggestion.dart';
import '../repositories/cs_logs_repository.dart';

class GetCsLogsUseCase {
  const GetCsLogsUseCase(this._repository);
  final CsLogsRepository _repository;

  Future<Either<String, PaginatedResult<CsLog>>> call(CsLogQuery query) =>
      _repository.fetchLogs(query);
}

class GetCsLoginSuggestionsUseCase {
  const GetCsLoginSuggestionsUseCase(this._repository);
  final CsLogsRepository _repository;

  Future<Either<String, List<CsLoginSuggestion>>> call() =>
      _repository.fetchCsLoginSuggestions();
}
