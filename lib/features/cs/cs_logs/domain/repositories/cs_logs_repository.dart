import 'package:dartz/dartz.dart';
import '../../../../../core/entities/paginated_result.dart';
import '../entities/cs_log.dart';
import '../entities/cs_log_query.dart';
import '../entities/cs_login_suggestion.dart';

abstract class CsLogsRepository {
  Future<Either<String, PaginatedResult<CsLog>>> fetchLogs(CsLogQuery query);

  Future<Either<String, List<CsLoginSuggestion>>> fetchCsLoginSuggestions();
}
