import 'package:dio/dio.dart';
import 'package:el_csadmin/core/constants/endpoint.dart';
import 'package:el_csadmin/data/local/auth_session_store.dart';
import 'package:el_csadmin/data/remote/dio_interceptor.dart';
import 'package:el_csadmin/injector.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthStore extends AuthSessionStore {
  @override
  String get token => 'token-123';
}

void main() {
  setUp(() => locator.registerSingleton<AuthSessionStore>(_FakeAuthStore()));
  tearDown(() => locator.unregister<AuthSessionStore>());

  Map<String, dynamic> headersFor(String path) {
    final options = RequestOptions(
      path: path,
      headers: {'Authorization': 'Bearer stale'},
    );
    DioInterceptor().onRequest(options, RequestInterceptorHandler());
    return options.headers;
  }

  test('logout sends the session token so the server can end the session', () {
    expect(headersFor(Endpoint.signOut)['Authorization'], 'Bearer token-123');
  });

  test('login and CS reset password stay without a token', () {
    expect(headersFor(Endpoint.signIn), isNot(contains('Authorization')));
    expect(
      headersFor(Endpoint.resetPasswordCs),
      isNot(contains('Authorization')),
    );
  });

  test('other requests send the session token', () {
    expect(headersFor('cs/get-list')['Authorization'], 'Bearer token-123');
  });
}
