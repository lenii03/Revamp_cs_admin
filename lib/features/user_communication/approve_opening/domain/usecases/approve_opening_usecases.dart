import 'package:dartz/dartz.dart';

import '../../../../../core/entities/paginated_result.dart';
import '../entities/opening_account.dart';
import '../entities/opening_account_query.dart';
import '../entities/opening_account_suggestion.dart';
import '../repositories/approve_opening_repository.dart';

class GetOpeningAccountsUseCase {
  const GetOpeningAccountsUseCase(this._repository);
  final ApproveOpeningRepository _repository;

  Future<Either<String, PaginatedResult<OpeningAccount>>> call(
    OpeningAccountQuery query,
  ) => _repository.fetchAccounts(query);
}

class GetOpeningAccountSuggestionsUseCase {
  const GetOpeningAccountSuggestionsUseCase(this._repository);
  final ApproveOpeningRepository _repository;

  Future<Either<String, List<OpeningAccountSuggestion>>> call() =>
      _repository.fetchSuggestions();
}

class SendOpeningAccountEmailUseCase {
  const SendOpeningAccountEmailUseCase(this._repository);
  final ApproveOpeningRepository _repository;

  Future<Either<String, Unit>> call(OpeningAccount account) =>
      _repository.sendEmail(account);
}
