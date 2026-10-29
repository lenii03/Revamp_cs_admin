import 'package:dartz/dartz.dart';
import '../../../../data/local/session_service.dart';
import '../../../../data/repositories/login_repository.dart';
import 'auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final LoginRepository loginRepository;
  final SessionService sessionService;

  AuthRepositoryImpl({
    required this.loginRepository,
    required this.sessionService,
  });

  @override
  Future<Either<String, LoginUserModel>> login(
    String username,
    String password,
  ) async {
    final Map<String, dynamic> form = {
      "LoginId": username,
      "Password": password,
    };
    final result = await loginRepository.login(form);
    // Same as the old app: Manage CS sends this password for new CS accounts.
    if (result.isRight()) {
      await sessionService.write(SessionKey.password, password);
    }
    return result;
  }

  @override
  Future<Either<String, String>> resetPassword(String loginId) async {
    final Map<String, dynamic> form = {"LoginId": loginId};
    return await loginRepository.resetPasswordCS(form);
  }
}
