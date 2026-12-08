import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/api/secure_store.dart';
import 'package:meal_planner/features/auth/auth_notifier.dart';
import 'package:meal_planner/features/auth/auth_state.dart';
import 'package:meal_planner/features/settings/settings_notifier.dart';
import 'package:meal_planner/features/settings/settings_screen.dart';
import 'package:provider/provider.dart';

import '../../core/api/failing_secure_store.dart';
import '../../core/api/fake_secure_store.dart';
import '../../core/api/gated_delete_secure_store.dart';
import 'fake_settings.dart';

/// SettingsScreen pushed over a home page, as AppShell does, so the back
/// button and the pop after sign-out can be checked.
Future<(SettingsNotifier, AuthNotifier)> pumpSettings(
  WidgetTester tester, {
  Map<String, Object> values = const {},
  SecureStore? store,
}) async {
  final settings = await fakeSettings(values);
  final auth = AuthNotifier(store ?? FakeSecureStore('fake-jwt-alice'));
  addTearDown(auth.dispose);
  await auth.load();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsNotifier>.value(value: settings),
        ChangeNotifierProvider<AuthNotifier>.value(value: auth),
      ],
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
              ),
              child: const Text('home'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('home'));
  await tester.pumpAndSettle();
  return (settings, auth);
}

Finder signOutTile() => find.widgetWithText(ListTile, 'Выйти');

void main() {
  testWidgets('a pushed screen with a back button (R28)', (tester) async {
    await pumpSettings(tester);

    expect(find.text('Настройки'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsNothing);
  });

  group('theme', () {
    testWidgets('the switch shows the stored dark theme', (tester) async {
      await pumpSettings(tester, values: {'theme_mode': 2});

      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isTrue,
      );
    });

    testWidgets('the switch turns dark on and off', (tester) async {
      final (settings, _) = await pumpSettings(tester);

      await tester.tap(find.text('Тёмная тема'));
      await tester.pump();
      expect(settings.themeMode, ThemeMode.dark);
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isTrue,
      );

      await tester.tap(find.text('Тёмная тема'));
      await tester.pump();
      expect(settings.themeMode, ThemeMode.light);
    });
  });

  group('default filter', () {
    testWidgets('shows the stored filter', (tester) async {
      await pumpSettings(tester, values: {'default_filter': 'overdue'});

      expect(find.text('Просрочено'), findsOneWidget);
    });

    testWidgets('choosing in the dropdown changes the filter', (tester) async {
      final (settings, _) = await pumpSettings(tester);
      expect(find.text('Все'), findsOneWidget);

      await tester.tap(find.byKey(const Key('defaultFilter')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Готово').last);
      await tester.pumpAndSettle();

      expect(settings.defaultFilter, 'done');

      await tester.tap(find.byKey(const Key('defaultFilter')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Все').last);
      await tester.pumpAndSettle();

      expect(settings.defaultFilter, isNull);
    });
  });

  group('sign out', () {
    testWidgets('asks first; Cancel keeps the user signed in', (tester) async {
      final store = FakeSecureStore('fake-jwt-alice');
      final (_, auth) = await pumpSettings(tester, store: store);

      await tester.tap(signOutTile());
      await tester.pumpAndSettle();
      expect(find.text('Выйти из аккаунта?'), findsOneWidget);

      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();

      expect(find.text('Выйти из аккаунта?'), findsNothing);
      expect(auth.state, isA<AuthSignedIn>());
      expect(store.token, 'fake-jwt-alice');
      expect(find.byType(SettingsScreen), findsOneWidget);
    });

    testWidgets('Confirm signs out and closes the screen', (tester) async {
      final store = FakeSecureStore('fake-jwt-alice');
      final (_, auth) = await pumpSettings(tester, store: store);

      await tester.tap(signOutTile());
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Выйти'),
        ),
      );
      await tester.pumpAndSettle();

      expect(auth.state, isA<AuthSignedOut>());
      expect(store.token, isNull);
      expect(find.byType(SettingsScreen), findsNothing);
    });

    testWidgets('in flight: disabled with a spinner (R26)', (tester) async {
      final store = GatedDeleteSecureStore('fake-jwt-alice');
      await pumpSettings(tester, store: store);

      await tester.tap(signOutTile());
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Выйти'),
        ),
      );
      await tester.pump();

      final tile = tester.widget<ListTile>(signOutTile());
      expect(tile.enabled, isFalse);
      expect(tile.onTap, isNull);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(store.deleteCount, 1);

      store.deleteGate.complete();
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsNothing);
    });

    testWidgets('a storage failure: a message, still signed in, tile enabled', (
      tester,
    ) async {
      final store = FailingSecureStore(
        token: 'fake-jwt-alice',
        deleteError: storageFailure(),
      );
      final (_, auth) = await pumpSettings(tester, store: store);

      await tester.tap(signOutTile());
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Выйти'),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));

      expect(
        find.text('Не удалось выйти. Попробуйте ещё раз.'),
        findsOneWidget,
      );
      expect(auth.state, isA<AuthSignedIn>());
      expect(tester.widget<ListTile>(signOutTile()).enabled, isTrue);
      expect(find.byType(SettingsScreen), findsOneWidget);
    });
  });
}
