import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:meal_planner/core/api/secure_store.dart';

/// The real [SecureStore]: the token lives in the Keychain (iOS/macOS) or the
/// Keystore (Android). Built only in main.dart (R19); tests use fakes.
class SecureStorage implements SecureStore {
  SecureStorage([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const _tokenKey = 'auth_token';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> readToken() => _storage.read(key: _tokenKey);

  @override
  Future<void> writeToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  @override
  Future<void> deleteToken() => _storage.delete(key: _tokenKey);
}
