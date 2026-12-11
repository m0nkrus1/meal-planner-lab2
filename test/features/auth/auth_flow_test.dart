import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/api/secure_store.dart';
import 'package:meal_planner/core/app_shell.dart';
import 'package:meal_planner/core/ui/state_views.dart';
import 'package:meal_planner/features/auth/auth_screen.dart';
import 'package:meal_planner/main.dart';

import '../../core/api/fake_secure_store.dart';
import '../../core/api/gated_secure_store.dart';
import '../../core/fake_dependencies.dart';
import 'loaded_auth.dart';
import '../settings/fake_settings.dart';

Future<void> pumpApp(WidgetTester tester, SecureStore store) async {
  final settings = await fakeSettings();
  await tester.pumpWidget(
    MealPlannerApp(
      deps: fakeDependencies(),
      auth: loadedAuth(store),
      settings: settings,
    ),
  );
}

void main() {
  testWidgets('sign in opens the app, sign out returns to the login screen', (
    tester,
  ) async {
    final store = FakeSecureStore();
    await pumpApp(tester, store);
    await tester.pumpAndSettle();
    expect(find.byType(AuthScreen), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'alice');
    await tester.enterText(find.byType(TextFormField).last, 'secret');
    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();

    expect(find.byType(AppShell), findsOneWidget);
    expect(find.byType(AuthScreen), findsNothing);
    expect(store.token, 'fake-jwt-alice');

    await tester.tap(find.byTooltip('Выйти'));
    await tester.pumpAndSettle();

    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.byType(AppShell), findsNothing);
    expect(store.token, isNull);
  });

  testWidgets('a stored token opens the app signed in after a restart (R29)', (
    tester,
  ) async {
    await pumpApp(tester, FakeSecureStore('fake-jwt-alice'));
    await tester.pumpAndSettle();

    expect(find.byType(AppShell), findsOneWidget);
    expect(find.byType(AuthScreen), findsNothing);
  });

  testWidgets('no flash of the login screen while the token is read', (
    tester,
  ) async {
    final store = GatedSecureStore('fake-jwt-alice');
    await pumpApp(tester, store);
    await tester.pump();

    expect(find.byType(LoadingView), findsOneWidget);
    expect(find.byType(AuthScreen), findsNothing);

    store.readGate.complete();
    await tester.pumpAndSettle();

    expect(find.byType(AppShell), findsOneWidget);
    expect(find.byType(AuthScreen), findsNothing);
  });

  testWidgets('signing in again after a sign-out starts a fresh app', (
    tester,
  ) async {
    final store = FakeSecureStore('fake-jwt-alice');
    await pumpApp(tester, store);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Выйти'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'bob');
    await tester.enterText(find.byType(TextFormField).last, 'secret');
    await tester.tap(find.text('Войти'));
    await tester.pumpAndSettle();

    expect(find.byType(AppShell), findsOneWidget);
    expect(store.token, 'fake-jwt-bob');
  });
}
