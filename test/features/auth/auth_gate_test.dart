import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meal_planner/core/api/api_client.dart';
import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/core/api/secure_store.dart';
import 'package:meal_planner/core/app_shell.dart';
import 'package:meal_planner/core/dependencies.dart';
import 'package:meal_planner/core/ui/state_views.dart';
import 'package:meal_planner/features/auth/auth_gate.dart';
import 'package:meal_planner/features/auth/auth_notifier.dart';
import 'package:meal_planner/features/auth/auth_screen.dart';
import 'package:meal_planner/features/settings/settings_notifier.dart';
import 'package:meal_planner/main.dart';
import 'package:provider/provider.dart';

import '../../core/api/fake_secure_store.dart';
import '../../core/api/gated_secure_store.dart';
import '../../core/fake_dependencies.dart';
import '../catalogue/memory_catalogue_cache.dart';
import '../settings/fake_settings.dart';

/// [load] reads the token before the first frame; pass false to stay in Loading.
Future<AuthNotifier> pumpGate(
  WidgetTester tester,
  SecureStore store, {
  bool load = true,
  Dependencies Function(AuthNotifier auth)? deps,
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
      child: MaterialApp(
        home: AuthGate(deps: deps?.call(auth) ?? fakeDependencies()),
      ),
    ),
  );
  return auth;
}

const _apiHost = 'mock.test';

/// The real wiring from main.dart (R19), but the collection host answers
/// [status] and the catalogue host an empty search. No network.
Dependencies Function(AuthNotifier) wiredDeps(SecureStore store, int status) =>
    (auth) => buildDependencies(
      mealDbHost: 'mealdb.test',
      apiHost: _apiHost,
      storage: store,
      auth: auth,
      catalogueCache: MemoryCatalogueCache(),
      createApiClient:
          ({
            required String host,
            required String basePath,
            SecureStore? storage,
            void Function()? onUnauthorized,
          }) => ApiClient(
            MockClient(
              (request) async => request.url.host == _apiHost
                  ? http.Response('[]', status)
                  : http.Response('{"meals": null}', 200),
            ),
            host: host,
            basePath: basePath,
            storage: storage,
            onUnauthorized: onUnauthorized,
          ),
    );

/// The Dependencies the gate was built with.
Dependencies gateDeps(WidgetTester tester) =>
    tester.widget<AuthGate>(find.byType(AuthGate)).deps;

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

  group('401 from the collection API (F3)', () {
    testWidgets('signs out: the login screen, token deleted', (tester) async {
      final store = FakeSecureStore('fake-jwt-alice');
      await pumpGate(tester, store, deps: wiredDeps(store, 401));
      await tester.pumpAndSettle();

      await tester.runAsync(
        () => expectLater(
          gateDeps(tester).collectionRepository.getAll(),
          throwsA(isA<UnauthorizedException>()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AuthScreen), findsOneWidget);
      expect(find.byType(AppShell), findsNothing);
      expect(store.token, isNull);
    });

    testWidgets('a 200 keeps the user in the app', (tester) async {
      final store = FakeSecureStore('fake-jwt-alice');
      await pumpGate(tester, store, deps: wiredDeps(store, 200));
      await tester.pumpAndSettle();

      await tester.runAsync(gateDeps(tester).collectionRepository.getAll);
      await tester.pumpAndSettle();

      expect(find.byType(AppShell), findsOneWidget);
      expect(find.byType(AuthScreen), findsNothing);
      expect(store.token, 'fake-jwt-alice');
    });
  });
}
