import '../../core/logging/w_log.dart';
import 'secure_key_value_store.dart';

/// Holds the active authenticated CS session.
///
/// Storage tiers:
/// - **OS-level secure storage** ([SecureKeyValueStore]): auth [token],
///   mirrored in memory so synchronous callers (e.g. Dio interceptors) can read
///   it without blocking.
/// - **In-memory only**: [loginId], [permissions], and [activePassword] are
///   never persisted to disk and vanish automatically on logout or app exit.
class AuthSessionStore {
  AuthSessionStore({SecureKeyValueStore? secureStore})
    : _secureStore = secureStore ?? const FlutterSecureKeyValueStore();

  static const String _secureTokenKey = 'cs_admin_auth_token';

  final SecureKeyValueStore _secureStore;

  String _token = '';
  String _loginId = '';
  int _permissions = 0;
  String _activePassword = '';

  String get token => _token;
  String get loginId => _loginId;
  int get permissions => _permissions;
  String get activePassword => _activePassword;
  bool get isAuthenticated => _token.isNotEmpty;

  Future<AuthSessionStore> init() async {
    try {
      _token = await _secureStore.read(_secureTokenKey) ?? '';
    } catch (error) {
      _token = '';
      WLog.error(
        name: 'AuthSessionStore.init',
        description: 'Failed to read auth token from secure storage: $error',
      );
    }
    return this;
  }

  Future<void> setToken(String token) async {
    _token = token;
    try {
      if (token.isEmpty) {
        await _secureStore.delete(_secureTokenKey);
      } else {
        await _secureStore.write(_secureTokenKey, token);
      }
    } catch (error) {
      WLog.error(
        name: 'AuthSessionStore.setToken',
        description: 'Failed to persist auth token in secure storage: $error',
      );
    }
  }

  void setLoginId(String loginId) {
    _loginId = loginId;
  }

  void setPermissions(int permissions) {
    _permissions = permissions;
  }

  void setActivePassword(String password) {
    _activePassword = password;
  }

  void clearActivePassword() {
    _activePassword = '';
  }

  Future<void> saveLoginSession({
    required String token,
    required String loginId,
    required int permissions,
    String? password,
  }) async {
    await setToken(token);
    _loginId = loginId;
    _permissions = permissions;
    if (password != null) {
      _activePassword = password;
    }
  }

  /// Clears all authentication session state (secure token and all in-memory
  /// credentials/metadata).
  Future<void> clearSession() async {
    _token = '';
    _loginId = '';
    _permissions = 0;
    _activePassword = '';
    try {
      await _secureStore.delete(_secureTokenKey);
    } catch (error) {
      WLog.error(
        name: 'AuthSessionStore.clearSession',
        description: 'Failed to delete auth token from secure storage: $error',
      );
    }
  }
}
