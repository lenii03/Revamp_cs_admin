import 'package:el_csadmin/data/local/session_service.dart';

abstract class ManageCsLocalDataSource {
  String get activeLoginId;
  String get activePassword;
}

class ManageCsLocalDataSourceImpl implements ManageCsLocalDataSource {
  const ManageCsLocalDataSourceImpl(this._sessionService);

  final SessionService _sessionService;

  @override
  String get activeLoginId => _sessionService.read(SessionKey.loginId);

  @override
  String get activePassword => _sessionService.read(SessionKey.password);
}
