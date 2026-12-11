import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/api/secure_store.dart';
import 'package:meal_planner/features/auth/auth_notifier.dart';
import 'package:meal_planner/features/auth/auth_state.dart';

import '../../core/api/failing_secure_store.dart';
import '../../core/api/fake_secure_store.dart';
import '../../core/api/gated_secure_store.dart';

AuthNotifier build(SecureStore store) {
  final notifier = AuthNotifier(store);
  addTearDown(notifier.dispose);
  return notifier;
}

void main() {
  test('starts in Loading, so there is no flash of the login screen', () {
    expect(build(FakeSecureStore()).state, isA<AuthLoading>());
  });

  group('load', () {
    test('no token means signed out', () async {
      final notifier = build(FakeSecureStore());

      await notifier.load();

      expect(notifier.state, isA<AuthSignedOut>());
    });

    test('a stored token means signed in (R29)', () async {
      final notifier = build(FakeSecureStore('fake-jwt-alice'));

      await notifier.load();

      expect(notifier.state, isA<AuthSignedIn>());
    });

    test('an empty token means signed out', () async {
      final notifier = build(FakeSecureStore(''));

      await notifier.load();

      expect(notifier.state, isA<AuthSignedOut>());
    });

    test('a storage failure means signed out', () async {
      final notifier = build(FailingSecureStore.allFailing());

      await notifier.load();

      expect(notifier.state, isA<AuthSignedOut>());
    });

    test('a missing plugin means signed out', () async {
      final notifier = build(
        FailingSecureStore.allFailing(MissingPluginException('no plugin')),
      );

      await notifier.load();

      expect(notifier.state, isA<AuthSignedOut>());
    });

    test('notifies once, with the final state', () async {
      final notifier = build(FakeSecureStore('t'));
      final seen = <AuthState>[];
      notifier.addListener(() => seen.add(notifier.state));

      await notifier.load();

      expect(seen, [isA<AuthSignedIn>()]);
    });
  });

  group('signIn', () {
    test('writes fake-jwt-<username> and signs in', () async {
      final store = FakeSecureStore();
      final notifier = build(store);
      await notifier.load();

      await notifier.signIn('alice', 'secret');

      expect(store.token, 'fake-jwt-alice');
      expect(notifier.state, isA<AuthSignedIn>());
    });

    test('trims the username', () async {
      final store = FakeSecureStore();
      final notifier = build(store);

      await notifier.signIn('  alice  ', 'secret');

      expect(store.token, 'fake-jwt-alice');
    });

    test('a password of exactly 4 characters is accepted', () async {
      final store = FakeSecureStore();
      final notifier = build(store);

      await notifier.signIn('alice', '1234');

      expect(store.token, isNotNull);
    });

    test(
      'a password under 4 characters is an ArgumentError, nothing written',
      () async {
        final store = FakeSecureStore();
        final notifier = build(store);
        await notifier.load();

        await expectLater(
          notifier.signIn('alice', '123'),
          throwsA(
            isA<ArgumentError>().having(
              (e) => e.toString(),
              'message',
              isNot(contains('123')), // the password never reaches a message
            ),
          ),
        );

        expect(store.token, isNull);
        expect(notifier.state, isA<AuthSignedOut>());
      },
    );

    test('a blank username is an ArgumentError, nothing written', () async {
      final store = FakeSecureStore();
      final notifier = build(store);

      await expectLater(
        notifier.signIn('   ', 'secret'),
        throwsA(isA<ArgumentError>()),
      );

      expect(store.token, isNull);
    });

    test(
      'a failing store: the error reaches the caller, state is unchanged',
      () async {
        final store = FailingSecureStore(writeError: storageFailure());
        final notifier = build(store);
        await notifier.load();

        await expectLater(
          notifier.signIn('alice', 'secret'),
          throwsA(isA<PlatformException>()),
        );

        expect(notifier.state, isA<AuthSignedOut>());
      },
    );
  });

  group('signOut', () {
    test('deletes the token and signs out (R29)', () async {
      final store = FakeSecureStore('fake-jwt-alice');
      final notifier = build(store);
      await notifier.load();
      expect(notifier.state, isA<AuthSignedIn>());

      await notifier.signOut();

      expect(store.token, isNull);
      expect(notifier.state, isA<AuthSignedOut>());
    });

    test('if the token cannot be deleted the user stays signed in', () async {
      final store = FailingSecureStore(
        token: 'fake-jwt-alice',
        deleteError: storageFailure(),
      );
      final notifier = build(store);
      await notifier.load();

      await expectLater(notifier.signOut(), throwsA(isA<PlatformException>()));

      expect(notifier.state, isA<AuthSignedIn>());
      expect(store.token, 'fake-jwt-alice');
    });

    test('is idempotent: a second signOut does not notify (F3)', () async {
      final notifier = build(FakeSecureStore('fake-jwt-alice'));
      await notifier.load();
      var notified = 0;
      notifier.addListener(() => notified++);

      await notifier.signOut();
      await notifier.signOut();

      expect(notifier.state, isA<AuthSignedOut>());
      expect(notified, 1);
    });
  });

  group('dispose during load (R12)', () {
    test('a late token does not notify or throw', () async {
      final store = GatedSecureStore('t');
      final notifier = AuthNotifier(store);
      var notifications = 0;
      notifier.addListener(() => notifications++);

      final pending = notifier.load();
      notifier.dispose();
      store.readGate.complete();
      await pending; // without the _disposed flag this throws in debug

      expect(notifications, 0);
    });

    test('a late storage error does not notify or throw', () async {
      final store = GatedSecureStore('t');
      final notifier = AuthNotifier(store);
      var notifications = 0;
      notifier.addListener(() => notifications++);

      final pending = notifier.load();
      notifier.dispose();
      store.readGate.completeError(storageFailure());
      await pending;

      expect(notifications, 0);
    });
  });
}
