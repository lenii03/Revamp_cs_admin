import 'package:dartz/dartz.dart';
import '../../../../../core/entities/paginated_result.dart';
import '../entities/cs_user_suggestion.dart';
import '../entities/manage_cs_params.dart';
import '../entities/manage_cs_user.dart';
import '../repositories/manage_cs_repository.dart';

class GetManageCsUsersUseCase {
  const GetManageCsUsersUseCase(this._repository);
  final ManageCsRepository _repository;

  Future<Either<String, PaginatedResult<ManageCsUser>>> call(
    CsUserQuery query,
  ) => _repository.fetchUsers(query);
}

class GetCsUserSuggestionsUseCase {
  const GetCsUserSuggestionsUseCase(this._repository);
  final ManageCsRepository _repository;

  Future<Either<String, List<CsUserSuggestion>>> call() =>
      _repository.fetchSuggestions();
}

class AddManageCsUserUseCase {
  const AddManageCsUserUseCase(this._repository);
  final ManageCsRepository _repository;
  Future<Either<String, void>> call(CreateCsUserParams params) =>
      _repository.addUser(params);
}

class EditManageCsUserUseCase {
  const EditManageCsUserUseCase(this._repository);
  final ManageCsRepository _repository;
  Future<Either<String, void>> call(UpdateCsUserParams params) =>
      _repository.editUser(params);
}

class DeleteManageCsUserUseCase {
  const DeleteManageCsUserUseCase(this._repository);
  final ManageCsRepository _repository;
  Future<Either<String, void>> call(String loginId) =>
      _repository.deleteUser(loginId);
}

class ResetManageCsPasswordUseCase {
  const ResetManageCsPasswordUseCase(this._repository);
  final ManageCsRepository _repository;
  Future<Either<String, void>> call(ResetCsPasswordParams params) =>
      _repository.resetPassword(params);
}
