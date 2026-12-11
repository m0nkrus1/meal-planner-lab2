import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart'
    show MissingPluginException, PlatformException;
import 'package:meal_planner/core/api/secure_store.dart';
import 'package:meal_planner/features/auth/auth_state.dart';

/// Owns "is the user signed in" (R17, R29). The backend has no login endpoint,
/// so sign-in is fake: a valid name and password put a token into the secure
/// store. It knows nothing about widgets or navigation.
class AuthNotifier extends ChangeNotifier {
  AuthNotifier(this._storage);

  /// One source for the rule: the form validator and signIn both use it.
  static const minPasswordLength = 4;

  final SecureStore _storage;
  AuthState _state = const AuthLoading();
  bool _disposed = false;

  AuthState get state => _state;

  /// Reads the stored token at start. A token means signed in. If the store
  /// cannot be read (keystore failure, no plugin on this platform) the user is
  /// simply signed out.
  Future<void> load() async {
    try {
      final token = await _storage.readToken();
      _emit(
        token == null || token.isEmpty
            ? const AuthSignedOut()
            : const AuthSignedIn(),
      );
    } on PlatformException {
      _emit(const AuthSignedOut());
    } on MissingPluginException {
      _emit(const AuthSignedOut());
    }
  }

  /// Throws ArgumentError for input the form should have stopped (a
  /// programming error here) and lets the store's PlatformException through,
  /// so the screen can tell the user. The password is never stored or logged.
  Future<void> signIn(String username, String password) async {
    final name = username.trim();
    if (name.isEmpty) {
      throw ArgumentError.value(username, 'username', 'must not be blank');
    }
    if (password.length < minPasswordLength) {
      throw ArgumentError(
        'password must have at least $minPasswordLength characters',
      );
    }
    await _storage.writeToken('fake-jwt-$name');
    _emit(const AuthSignedIn());
  }

  /// Deletes the token (R29). If the store cannot delete it the user stays
  /// signed in and the PlatformException reaches the caller.
  ///
  /// Idempotent: several requests can fail with 401 at once (F3), and each
  /// calls signOut. Once signed out, the rest do nothing.
  Future<void> signOut() async {
    if (_state is AuthSignedOut) return;
    await _storage.deleteToken();
    _emit(const AuthSignedOut());
  }

  /// R12: a result that arrives after dispose must not notify.
  void _emit(AuthState next) {
    if (_disposed) return;
    _state = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
