import 'dart:async';

import 'package:meal_planner/core/api/secure_store.dart';

/// deleteToken() waits until the test opens [deleteGate], so sign-out can be
/// left in flight (R26: the button is disabled meanwhile).
class GatedDeleteSecureStore implements SecureStore {
  GatedDeleteSecureStore([this.token]);

  String? token;
  final deleteGate = Completer<void>();
  int deleteCount = 0;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> writeToken(String value) async => token = value;

  @override
  Future<void> deleteToken() async {
    deleteCount++;
    await deleteGate.future;
    token = null;
  }
}
