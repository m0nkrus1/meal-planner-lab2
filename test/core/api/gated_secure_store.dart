import 'dart:async';

import 'package:meal_planner/core/api/secure_store.dart';

/// readToken() and writeToken() wait until the test opens their gate, so a test
/// can leave a request in flight, dispose a notifier, or tap a button twice.
class GatedSecureStore implements SecureStore {
  GatedSecureStore([this.token]);

  String? token;
  final readGate = Completer<void>();
  final writeGate = Completer<void>();
  int writeCount = 0;

  @override
  Future<String?> readToken() async {
    await readGate.future;
    return token;
  }

  @override
  Future<void> writeToken(String value) async {
    writeCount++;
    await writeGate.future;
    token = value;
  }

  @override
  Future<void> deleteToken() async {
    token = null;
  }
}
