import 'package:dartz/dartz.dart';
import '../../../../../core/entities/paginated_result.dart';
import '../entities/cs_user_suggestion.dart';
import '../entities/manage_cs_params.dart';
import '../entities/manage_cs_user.dart';

abstract class ManageCsRepository {
  Future<Either<String, PaginatedResult<ManageCsUser>>> fetchUsers(
    CsUserQuery query,
  );

  Future<Either<String, List<CsUserSuggestion>>> fetchSuggestions();

  Future<Either<String, void>> addUser(CreateCsUserParams params);
  Future<Either<String, void>> editUser(UpdateCsUserParams params);
  Future<Either<String, void>> deleteUser(String loginId);
  Future<Either<String, void>> resetPassword(ResetCsPasswordParams params);
}
