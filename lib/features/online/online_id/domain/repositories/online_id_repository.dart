import 'package:dartz/dartz.dart';
import '../../../../../core/entities/paginated_result.dart';
import '../../data/models/account_link_model.dart';
import '../entities/online_user.dart';
import '../entities/online_user_params.dart';
import '../entities/online_user_query.dart';
import '../entities/online_user_suggestion.dart';

abstract class OnlineIdRepository {
  Future<Either<String, PaginatedResult<OnlineUser>>> fetchOnlineIds(
    OnlineUserQuery query,
  );
  Future<Either<String, List<OnlineUserSuggestion>>> fetchSuggestions();
  Future<Either<String, String>> addOnlineUser1(Map<String, dynamic> payload);
  Future<Either<String, String>> saveOnlineUser(SaveOnlineUserParams params);
  Future<Either<String, String>> deleteOnlineUser(
    DeleteOnlineUserParams params,
  );
  Future<Either<String, List<AccountLinkModel>>> fetchAccountLinks();
  Future<Either<String, List<AccountLinkModel>>> fetchLinkedAccounts(
    String loginId,
  );
  Future<Either<String, String>> resetPasswordOrPin(
    Map<String, dynamic> payload,
  );
  Future<Either<String, Unit>> updateUserStatus(String loginId, int status);
  Future<Either<String, Unit>> sendOpeningAccountEmail(String loginId);
}
