import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/api/secure_store.dart';
import 'package:meal_planner/core/app_shell.dart';
import 'package:meal_planner/core/routes.dart';
import 'package:meal_planner/features/about/about_screen.dart';
import 'package:meal_planner/features/auth/auth_notifier.dart';
import 'package:meal_planner/features/auth/auth_state.dart';
import 'package:meal_planner/features/catalogue/catalogue_list_screen.dart';
import 'package:meal_planner/features/collection/collection_list_screen.dart';
import 'package:meal_planner/features/settings/settings_notifier.dart';
import 'package:meal_planner/features/settings/settings_screen.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

import '../features/settings/fake_settings.dart';
import 'api/failing_secure_store.dart';
import 'api/fake_secure_store.dart';
import 'fake_dependencies.dart';

/// AuthNotifier and SettingsNotifier sit above the app in production, so they
/// do here too.
Future<AuthNotifier> pumpShell(
  WidgetTester tester, {
  int plans = 1,
  SecureStore? store,
}) async {
  final auth = AuthNotifier(store ?? FakeSecureStore('fake-jwt-alice'));
  addTearDown(auth.dispose);
  await auth.load();
  final settings = await fakeSettings();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsNotifier>.value(value: settings),
        ChangeNotifierProvider<AuthNotifier>.value(value: auth),
      ],
      child: MaterialApp(
        home: AppShell(deps: fakeDependencies(plans: plans)),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return auth;
}

/// The label in the bottom bar (the AppBar title may say the same word).
Finder navItem(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

Finder appBarTitle(String title) =>
    find.descendant(of: find.byType(AppBar), matching: find.text(title));

Finder inNavigationBar(Finder matching) =>
    find.descendant(of: find.byType(NavigationBar), matching: matching);

void main() {
  group('tabs and the shared AppBar', () {
    testWidgets('opens on the catalogue; the second tab shows the collection', (
      tester,
    ) async {
      await pumpShell(tester);

      expect(find.byType(CatalogueListScreen), findsOneWidget);
      expect(find.byType(CollectionListScreen), findsNothing); // offstage
      expect(appBarTitle('Каталог'), findsOneWidget);

      await tester.tap(navItem('Коллекция'));
      await tester.pumpAndSettle();

      expect(find.byType(CollectionListScreen), findsOneWidget);
      expect(find.byType(CatalogueListScreen), findsNothing); // offstage
      expect(appBarTitle('Коллекция'), findsOneWidget);
      expect(find.text('Soup 0'), findsOneWidget);
    });

    testWidgets('there is exactly one AppBar for both tabs', (tester) async {
      await pumpShell(tester);

      expect(find.byType(AppBar), findsOneWidget);

      await tester.tap(navItem('Коллекция'));
      await tester.pumpAndSettle();

      expect(find.byType(AppBar), findsOneWidget);
    });

    testWidgets('switching tabs keeps the catalogue search text', (
      tester,
    ) async {
      await pumpShell(tester);
      await tester.enterText(find.byType(TextField), 'soup');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      await tester.tap(navItem('Коллекция'));
      await tester.pumpAndSettle();
      await tester.tap(navItem('Каталог'));
      await tester.pumpAndSettle();

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller?.text, 'soup');
    });
  });

  group('sign out (R29)', () {
    testWidgets('the logout button deletes the token and signs out', (
      tester,
    ) async {
      final store = FakeSecureStore('fake-jwt-alice');
      final auth = await pumpShell(tester, store: store);
      expect(auth.state, isA<AuthSignedIn>());

      await tester.tap(find.byTooltip('Выйти'));
      await tester.pump();

      expect(store.token, isNull);
      expect(auth.state, isA<AuthSignedOut>());
    });

    testWidgets(
      'if the token cannot be deleted the user is told and stays in',
      (tester) async {
        final store = FailingSecureStore(
          token: 'fake-jwt-alice',
          deleteError: storageFailure(),
        );
        final auth = await pumpShell(tester, store: store);

        await tester.tap(find.byTooltip('Выйти'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 750));

        expect(
          find.text('Не удалось выйти. Попробуйте ещё раз.'),
          findsOneWidget,
        );
        expect(auth.state, isA<AuthSignedIn>());
        expect(store.token, 'fake-jwt-alice');
      },
    );
  });

  group('collection badge (R18, select)', () {
    testWidgets('the badge shows the collection count', (tester) async {
      await pumpShell(tester, plans: 3);

      expect(inNavigationBar(find.text('3')), findsOneWidget);
    });

    testWidgets('two plans show 2', (tester) async {
      await pumpShell(tester, plans: 2);

      expect(inNavigationBar(find.text('2')), findsOneWidget);
    });

    testWidgets('an empty collection hides the badge label', (tester) async {
      await pumpShell(tester, plans: 0);

      final badge = tester.widget<Badge>(find.byType(Badge));
      expect(badge.isLabelVisible, isFalse);
    });

    testWidgets('the badge follows a delete in the collection tab', (
      tester,
    ) async {
      await pumpShell(tester, plans: 3);
      await tester.tap(navItem('Коллекция'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Удалить').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Удалить'));
      await tester.pumpAndSettle();

      expect(inNavigationBar(find.text('2')), findsOneWidget);
      expect(inNavigationBar(find.text('3')), findsNothing);
    });
  });

  group('settings (R28)', () {
    testWidgets('the Настройки button opens SettingsScreen; back returns', (
      tester,
    ) async {
      await pumpShell(tester);

      await tester.tap(find.byTooltip('Настройки'));
      await tester.pumpAndSettle();

      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(appBarTitle('Настройки'), findsOneWidget);
      // The pushed route still finds the shell's ProfileNotifier.
      expect(find.text('Фото профиля'), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.byType(SettingsScreen), findsNothing);
      expect(appBarTitle('Каталог'), findsOneWidget);
    });
  });
  group('about (R28, R41)', () {
    testWidgets('the О приложении button opens AboutScreen; back returns', (
      tester,
    ) async {
      PackageInfo.setMockInitialValues(
        appName: 'Meal Planner',
        packageName: 'com.rauan.meal_planner',
        version: '1.0.1',
        buildNumber: '2',
        buildSignature: '',
      );
      await pumpShell(tester);

      await tester.tap(find.byTooltip('О приложении'));
      await tester.pumpAndSettle();

      expect(find.byType(AboutScreen), findsOneWidget);
      expect(appBarTitle('О приложении'), findsOneWidget);
      expect(find.text('1.0.1+2'), findsOneWidget);
      final route = ModalRoute.of(tester.element(find.byType(AboutScreen)));
      expect(route?.settings.name, aboutRoute);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.byType(AboutScreen), findsNothing);
      expect(appBarTitle('Каталог'), findsOneWidget);
    });
  });
}
