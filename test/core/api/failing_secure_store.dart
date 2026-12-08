import 'package:flutter/services.dart';
import 'package:meal_planner/core/api/secure_store.dart';

/// What a broken keystore throws on Android and iOS.
PlatformException storageFailure() =>
    PlatformException(code: 'storage_failure', message: 'keystore unavailable');

/// An in-memory store where each operation can be made to fail on its own, so
/// a test can read fine and still fail to write or delete.
class FailingSecureStore implements SecureStore {
  FailingSecureStore({
    this.token,
    this.readError,
    this.writeError,
    this.deleteError,
  });

  /// Every operation throws [error] (a PlatformException by default).
  factory FailingSecureStore.allFailing([Object? error]) {
    final e = error ?? storageFailure();
    return FailingSecureStore(readError: e, writeError: e, deleteError: e);
  }

  String? token;
  final Object? readError;
  final Object? writeError;
  final Object? deleteError;

  @override
  Future<String?> readToken() async {
    final error = readError;
    if (error != null) throw error;
    return token;
  }

  @override
  Future<void> writeToken(String value) async {
    final error = writeError;
    if (error != null) throw error;
    token = value;
  }

  @override
  Future<void> deleteToken() async {
    final error = deleteError;
    if (error != null) throw error;
    token = null;
  }
}
