import 'package:dartz/dartz.dart';
import '../../../../../core/entities/paginated_result.dart';
import '../entities/online_user.dart';
import '../entities/online_user_params.dart';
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

class SaveOnlineUserUseCase {
  const SaveOnlineUserUseCase(this._repository);
  final OnlineIdRepository _repository;
  Future<Either<String, String>> call(SaveOnlineUserParams params) =>
      _repository.saveOnlineUser(params);
}

/// Like the old app, a delete also unlinks every account linked to the user.
class DeleteOnlineUserUseCase {
  const DeleteOnlineUserUseCase(this._repository);
  final OnlineIdRepository _repository;
  Future<Either<String, String>> call(OnlineUser user) async {
    final linked = await _repository.fetchLinkedAccounts(user.loginId);
    return linked.fold(
      (error) async => Left(error),
      (accounts) => _repository.deleteOnlineUser(
        DeleteOnlineUserParams(
          user: user,
          unlinkAccountIds: accounts.map((account) => account.custId).toList(),
        ),
      ),
    );
  }
}

class UpdateOnlineUserStatusUseCase {
  const UpdateOnlineUserStatusUseCase(this._repository);
  final OnlineIdRepository _repository;
  Future<Either<String, Unit>> call(String loginId, int status) =>
      _repository.updateUserStatus(loginId, status);
}

class SendOnlineUserOpeningEmailUseCase {
  const SendOnlineUserOpeningEmailUseCase(this._repository);
  final OnlineIdRepository _repository;
  Future<Either<String, Unit>> call(String loginId) =>
      _repository.sendOpeningAccountEmail(loginId);
}

class ResetOnlineIdUseCase {
  const ResetOnlineIdUseCase(this._repository);
  final OnlineIdRepository _repository;
  Future<Either<String, String>> call(Map<String, dynamic> payload) =>
      _repository.resetPasswordOrPin(payload);
}
