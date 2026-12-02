import 'dart:async';

import 'package:dio/dio.dart';
import 'package:el_csadmin/core/constants/endpoint.dart';
import 'package:el_csadmin/core/network/session_expired_handler.dart';
import 'package:el_csadmin/data/local/session_service.dart';
import 'package:el_csadmin/injector.dart';

class DioInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final sessionService = locator<SessionService>();
    final token = sessionService.read(SessionKey.token);
    final isWithoutSession = _isWithoutSession(options.path);

    if (isWithoutSession) {
      options.headers.remove('Authorization');
    }

    options.headers.addAll({
      "Access-Control-Allow-Origin": "*",
      "Accept": "*/*",
      if (token.isNotEmpty && !isWithoutSession)
        "Authorization": "Bearer $token",
    });
    return super.onRequest(options, handler);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final path = err.requestOptions.path;
    if (err.response?.statusCode == 401 &&
        !_isWithoutSession(path) &&
        !_matches(path, Endpoint.signOut)) {
      unawaited(SessionExpiredHandler.handle());
    }
    handler.next(err);
  }

  /// Requests made before a session exists. Logout is not one of them: the
  /// server needs its token to end the session.
  bool _isWithoutSession(String path) =>
      _matches(path, Endpoint.signIn) ||
      _matches(path, Endpoint.resetPasswordCs);

  bool _matches(String path, String endpoint) => path
      .toLowerCase()
      .replaceFirst(RegExp(r'^/+'), '')
      .endsWith(endpoint.toLowerCase());
}