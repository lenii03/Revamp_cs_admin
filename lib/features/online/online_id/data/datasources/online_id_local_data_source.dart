import 'package:el_csadmin/data/local/session_service.dart';

abstract class OnlineIdLocalDataSource {
  String get activeLoginId;
}

class OnlineIdLocalDataSourceImpl implements OnlineIdLocalDataSource {
  const OnlineIdLocalDataSourceImpl(this._sessionService);

  final SessionService _sessionService;

  @override
  String get activeLoginId => _sessionService.read(SessionKey.loginId);
}
