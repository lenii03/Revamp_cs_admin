import 'package:dio/dio.dart';
import 'package:el_csadmin/core/logging/w_log.dart';
import 'package:el_csadmin/data/local/session_service.dart';
import 'package:el_csadmin/injector.dart';

/// Logs every API call to csLog.csv with the same rows as the old CS Admin,
/// which include the session token.
class CsLogInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = locator<SessionService>().read(SessionKey.token);
    WLog.info(
      name: LogId.dio,
      description:
          '${options.method} :: ${options.baseUrl}${options.path} :: '
          'parameter ${options.queryParameters} :: token Bearer $token',
    );
    handler.next(options);
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final options = response.requestOptions;
    WLog.success(
      name: LogId.dio,
      description:
          '${options.method} :: ${options.baseUrl}${options.path} :: '
          '${response.statusMessage}',
    );
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final options = err.requestOptions;
    final detail = err.type == DioExceptionType.badResponse
        ? '${err.response?.statusCode} :: ${err.response?.statusMessage}'
        : '${err.type} :: ${err.message}';
    WLog.error(
      name: LogId.dio,
      description:
          '${options.method} :: ${options.baseUrl}${options.path} :: $detail',
    );
    handler.next(err);
  }
}
