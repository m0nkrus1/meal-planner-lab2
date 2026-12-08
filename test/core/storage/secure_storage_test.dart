import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/storage/secure_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The plugin's own test hook: an in-memory platform instead of the keystore.
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('readToken is null when nothing is stored', () async {
    expect(await SecureStorage().readToken(), isNull);
  });

  test('writeToken then readToken returns the token', () async {
    final storage = SecureStorage();

    await storage.writeToken('fake-jwt-alice');

    expect(await storage.readToken(), 'fake-jwt-alice');
  });

  test('a new write replaces the old token', () async {
    final storage = SecureStorage();

    await storage.writeToken('one');
    await storage.writeToken('two');

    expect(await storage.readToken(), 'two');
  });

  test('deleteToken removes it (sign-out, R29)', () async {
    final storage = SecureStorage();
    await storage.writeToken('fake-jwt-alice');

    await storage.deleteToken();

    expect(await storage.readToken(), isNull);
  });

  test('the token is stored under one key, auth_token', () async {
    await SecureStorage().writeToken('fake-jwt-alice');

    const raw = FlutterSecureStorage();
    expect(await raw.read(key: 'auth_token'), 'fake-jwt-alice');
  });
}
