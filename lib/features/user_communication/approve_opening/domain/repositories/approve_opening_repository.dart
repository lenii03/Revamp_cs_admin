import 'package:dartz/dartz.dart';

import '../../../../../core/entities/paginated_result.dart';
import '../entities/opening_account.dart';
import '../entities/opening_account_query.dart';
import '../entities/opening_account_suggestion.dart';

abstract class ApproveOpeningRepository {
  Future<Either<String, PaginatedResult<OpeningAccount>>> fetchAccounts(
    OpeningAccountQuery query,
  );
  Future<Either<String, List<OpeningAccountSuggestion>>> fetchSuggestions();
  Future<Either<String, Unit>> sendEmail(OpeningAccount account);
}
