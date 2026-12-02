/// What ApiClient needs from token storage. The real implementation
/// (flutter_secure_storage) lives in core/storage and is built only in
/// main.dart; tests pass a fake. core/api never imports the plugin.
abstract interface class SecureStore {
  Future<String?> readToken();

  Future<void> writeToken(String token);

  Future<void> deleteToken();
}
