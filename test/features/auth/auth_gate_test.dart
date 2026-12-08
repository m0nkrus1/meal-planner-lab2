import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/api/secure_store.dart';
import 'package:meal_planner/core/app_shell.dart';
import 'package:meal_planner/core/ui/state_views.dart';
import 'package:meal_planner/features/auth/auth_gate.dart';
import 'package:meal_planner/features/auth/auth_notifier.dart';
import 'package:meal_planner/features/auth/auth_screen.dart';
import 'package:meal_planner/features/settings/settings_notifier.dart';
import 'package:provider/provider.dart';

import '../../core/api/fake_secure_store.dart';
import '../../core/api/gated_secure_store.dart';
import '../../core/fake_dependencies.dart';
import '../settings/fake_settings.dart';

/// [load] reads the token before the first frame; pass false to stay in Loading.
Future<AuthNotifier> pumpGate(
  WidgetTester tester,
  SecureStore store, {
  bool load = true,
}) async {
  final auth = AuthNotifier(store);
  addTearDown(auth.dispose);
  if (load) await auth.load();
  final settings = await fakeSettings();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsNotifier>.value(value: settings),
        ChangeNotifierProvider<AuthNotifier>.value(value: auth),
      ],
      child: MaterialApp(home: AuthGate(deps: fakeDependencies())),
    ),
  );
  return auth;
}

void main() {
  testWidgets('while the token is read: a loader, nothing else', (
    tester,
  ) async {
    await pumpGate(tester, GatedSecureStore(), load: false);
    await tester.pump();

    expect(find.byType(LoadingView), findsOneWidget);
    expect(find.byType(AuthScreen), findsNothing);
    expect(find.byType(AppShell), findsNothing);
  });

  testWidgets('no token: the login screen', (tester) async {
    await pumpGate(tester, FakeSecureStore());
    await tester.pumpAndSettle();

    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.byType(AppShell), findsNothing);
    expect(find.byType(LoadingView), findsNothing);
  });

  testWidgets('a token: the app', (tester) async {
    await pumpGate(tester, FakeSecureStore('fake-jwt-alice'));
    await tester.pumpAndSettle();

    expect(find.byType(AppShell), findsOneWidget);
    expect(find.byType(AuthScreen), findsNothing);
  });

  testWidgets('follows the state: sign in shows the app, sign out the login', (
    tester,
  ) async {
    final auth = await pumpGate(tester, FakeSecureStore());
    await tester.pumpAndSettle();
    expect(find.byType(AuthScreen), findsOneWidget);

    await auth.signIn('alice', 'secret');
    await tester.pumpAndSettle();
    expect(find.byType(AppShell), findsOneWidget);

    await auth.signOut();
    await tester.pumpAndSettle();
    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.byType(AppShell), findsNothing);
  });
}
