import 'package:dartz/dartz.dart';
import '../../../../../core/entities/paginated_result.dart';
import '../entities/online_user.dart';
import '../entities/online_user_query.dart';
import '../entities/online_user_suggestion.dart';
import '../repositories/online_id_repository.dart';

class GetOnlineIdsUseCase {
  const GetOnlineIdsUseCase(this._repository);
  final OnlineIdRepository _repository;
  Future<Either<String, PaginatedResult<OnlineUser>>> call(
    OnlineUserQuery query,
  ) => _repository.fetchOnlineIds(query);
}

class GetOnlineUserSuggestionsUseCase {
  const GetOnlineUserSuggestionsUseCase(this._repository);
  final OnlineIdRepository _repository;
  Future<Either<String, List<OnlineUserSuggestion>>> call() =>
      _repository.fetchSuggestions();
}

class SaveOnlineIdUseCase {
  const SaveOnlineIdUseCase(this._repository);
  final OnlineIdRepository _repository;
  Future<Either<String, String>> call(Map<String, dynamic> payload) =>
      _repository.addOnlineUser1(payload);
}

class ResetOnlineIdUseCase {
  const ResetOnlineIdUseCase(this._repository);
  final OnlineIdRepository _repository;
  Future<Either<String, String>> call(Map<String, dynamic> payload) =>
      _repository.resetPasswordOrPin(payload);
}
