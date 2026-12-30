import 'package:dartz/dartz.dart';
import '../../../../data/local/auth_session_store.dart';
import '../../../../data/repositories/login_repository.dart';
import 'auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final LoginRepository loginRepository;
  final AuthSessionStore authSessionStore;

  AuthRepositoryImpl({
    required this.loginRepository,
    required this.authSessionStore,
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
    // Kept strictly in memory — never persisted to disk.
    if (result.isRight()) {
      authSessionStore.setActivePassword(password);
    }
    return result;
  }

  @override
  Future<Either<String, String>> resetPassword(String loginId) async {
    final Map<String, dynamic> form = {"LoginId": loginId};
    return await loginRepository.resetPasswordCS(form);
  }
}
