import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/api/secure_store.dart';
import 'package:meal_planner/features/auth/auth_notifier.dart';

/// What main() does before runApp: an AuthNotifier whose load() has started
/// but is not awaited, so AuthGate still shows the loader on the first frame.
AuthNotifier loadedAuth(SecureStore store) {
  final auth = AuthNotifier(store);
  addTearDown(auth.dispose);
  unawaited(auth.load());
  return auth;
}
