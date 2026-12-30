import 'package:el_csadmin/data/local/auth_session_store.dart';

abstract class ManageCsLocalDataSource {
  String get activeLoginId;
  String get activePassword;
}

class ManageCsLocalDataSourceImpl implements ManageCsLocalDataSource {
  const ManageCsLocalDataSourceImpl(this._authSessionStore);

  final AuthSessionStore _authSessionStore;

  @override
  String get activeLoginId => _authSessionStore.loginId;

  @override
  String get activePassword => _authSessionStore.activePassword;
}
