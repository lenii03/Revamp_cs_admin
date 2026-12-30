import 'package:el_csadmin/data/local/auth_session_store.dart';

abstract class OnlineIdLocalDataSource {
  String get activeLoginId;
}

class OnlineIdLocalDataSourceImpl implements OnlineIdLocalDataSource {
  const OnlineIdLocalDataSourceImpl(this._authSessionStore);

  final AuthSessionStore _authSessionStore;

  @override
  String get activeLoginId => _authSessionStore.loginId;
}
