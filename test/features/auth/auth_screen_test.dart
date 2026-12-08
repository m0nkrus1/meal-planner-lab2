import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/api/secure_store.dart';
import 'package:meal_planner/features/auth/auth_notifier.dart';
import 'package:meal_planner/features/auth/auth_screen.dart';
import 'package:meal_planner/features/auth/auth_state.dart';
import 'package:provider/provider.dart';

import '../../core/api/failing_secure_store.dart';
import '../../core/api/fake_secure_store.dart';
import '../../core/api/gated_secure_store.dart';

Future<AuthNotifier> pumpScreen(WidgetTester tester, SecureStore store) async {
  final auth = AuthNotifier(store);
  addTearDown(auth.dispose);
  await tester.pumpWidget(
    ChangeNotifierProvider<AuthNotifier>.value(
      value: auth,
      child: const MaterialApp(home: AuthScreen()),
    ),
  );
  return auth;
}

Finder usernameField() => find.byType(TextFormField).first;

Finder passwordField() => find.byType(TextFormField).last;

EditableText editable(WidgetTester tester, Finder field) =>
    tester.widget<EditableText>(
      find.descendant(of: field, matching: find.byType(EditableText)),
    );

void main() {
  group('validation (R24)', () {
    testWidgets('empty fields show errors and sign-in is not called', (
      tester,
    ) async {
      final store = FakeSecureStore();
      final auth = await pumpScreen(tester, store);

      await tester.tap(find.text('Войти'));
      await tester.pump();

      expect(find.text('Введите имя пользователя'), findsOneWidget);
      expect(find.text('Введите пароль'), findsOneWidget);
      expect(store.token, isNull);
      expect(auth.state, isA<AuthLoading>());
    });

    testWidgets('a short password shows the minimum, nothing is written', (
      tester,
    ) async {
      final store = FakeSecureStore();
      await pumpScreen(tester, store);
      await tester.enterText(usernameField(), 'alice');
      await tester.enterText(passwordField(), '123');

      await tester.tap(find.text('Войти'));
      await tester.pump();

      expect(find.text('Минимум 4 символа'), findsOneWidget);
      expect(store.token, isNull);
    });

    testWidgets(
      'errors appear while typing, before the button (onUserInteraction)',
      (tester) async {
        await pumpScreen(tester, FakeSecureStore());

        await tester.enterText(passwordField(), '12');
        await tester.pump();

        expect(find.text('Минимум 4 символа'), findsOneWidget);
      },
    );
  });

  group('keyboard (R24)', () {
    testWidgets('the password is hidden', (tester) async {
      await pumpScreen(tester, FakeSecureStore());

      expect(editable(tester, passwordField()).obscureText, isTrue);
      expect(editable(tester, usernameField()).obscureText, isFalse);
    });

    testWidgets('Next on the username moves focus to the password', (
      tester,
    ) async {
      await pumpScreen(tester, FakeSecureStore());
      await tester.enterText(usernameField(), 'alice');

      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pump();

      expect(editable(tester, passwordField()).focusNode.hasFocus, isTrue);
    });
  });

  group('sign in', () {
    testWidgets('valid fields write the token and sign in', (tester) async {
      final store = FakeSecureStore();
      final auth = await pumpScreen(tester, store);
      await tester.enterText(usernameField(), 'alice');
      await tester.enterText(passwordField(), 'secret');

      await tester.tap(find.text('Войти'));
      await tester.pumpAndSettle();

      expect(store.token, 'fake-jwt-alice');
      expect(auth.state, isA<AuthSignedIn>());
    });

    testWidgets(
      'in flight: disabled with a spinner, a double tap writes once (R26)',
      (tester) async {
        final store = GatedSecureStore();
        await pumpScreen(tester, store);
        await tester.enterText(usernameField(), 'alice');
        await tester.enterText(passwordField(), 'secret');

        await tester.tap(find.text('Войти'));
        await tester.tap(find.text('Войти')); // no frame in between
        await tester.pump();

        expect(store.writeCount, 1);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull,
        );

        store.writeGate.complete();
        await tester.pumpAndSettle();

        expect(store.token, 'fake-jwt-alice');
        expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNotNull,
        );
      },
    );

    testWidgets('a storage failure shows a message and re-enables the button', (
      tester,
    ) async {
      final store = FailingSecureStore(writeError: storageFailure());
      final auth = await pumpScreen(tester, store);
      await tester.enterText(usernameField(), 'alice');
      await tester.enterText(passwordField(), 'secret');

      await tester.tap(find.text('Войти'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));

      expect(
        find.text('Не удалось сохранить вход на устройстве'),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull,
      );
      expect(auth.state, isA<AuthLoading>());
    });
  });
}
