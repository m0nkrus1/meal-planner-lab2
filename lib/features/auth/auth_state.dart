/// Is the user signed in? Sealed, so AuthGate's switch is exhaustive.
sealed class AuthState {
  const AuthState();
}

/// The stored token is being read: show a loader, not the login screen.
final class AuthLoading extends AuthState {
  const AuthLoading();
}

/// No token: show the login screen.
final class AuthSignedOut extends AuthState {
  const AuthSignedOut();
}

/// A token is stored: show the app.
final class AuthSignedIn extends AuthState {
  const AuthSignedIn();
}
