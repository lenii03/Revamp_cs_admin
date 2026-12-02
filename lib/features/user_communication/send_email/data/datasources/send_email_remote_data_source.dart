import 'package:el_csadmin/core/constants/endpoint.dart';
import 'package:el_csadmin/data/remote/dio_client.dart';

abstract class SendEmailRemoteDataSource {
  Future<void> sendForgotEmail({
    required String loginId,
    required int actionType,
    required String csLoginId,
  });
}

class SendEmailRemoteDataSourceImpl implements SendEmailRemoteDataSource {
  const SendEmailRemoteDataSourceImpl(this._client);
  final DioClient _client;

  @override
  Future<void> sendForgotEmail({
    required String loginId,
    required int actionType,
    required String csLoginId,
  }) async {
    await _client.post(
      Endpoint.sendEmailPINAndPasswordOnlineUser,
      data: {
        'LoginId': loginId,
        'ActionType': actionType,
        'CSLoginId': csLoginId,
      },
    );
  }
}
