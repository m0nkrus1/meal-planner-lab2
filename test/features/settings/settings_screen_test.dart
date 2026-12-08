import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/api/secure_store.dart';
import 'package:meal_planner/features/auth/auth_notifier.dart';
import 'package:meal_planner/features/auth/auth_state.dart';
import 'package:meal_planner/features/profile/profile_notifier.dart';
import 'package:meal_planner/features/settings/settings_notifier.dart';
import 'package:meal_planner/features/settings/settings_screen.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../../core/api/failing_secure_store.dart';
import '../../core/api/fake_secure_store.dart';
import '../../core/api/gated_delete_secure_store.dart';
import '../profile/fake_photo_permissions.dart';
import '../profile/fake_photo_picker.dart';
import 'fake_settings.dart';

/// SettingsScreen pushed over a home page, as AppShell does, so the back
/// button and the pop after sign-out can be checked.
Future<(SettingsNotifier, AuthNotifier)> pumpSettings(
  WidgetTester tester, {
  Map<String, Object> values = const {},
  SecureStore? store,
  FakePhotoPicker? picker,
  FakePhotoPermissions? permissions,
}) async {
  final settings = await fakeSettings(values);
  final profile = ProfileNotifier(
    settings,
    picker ?? FakePhotoPicker(path: '/docs/profile.jpg'),
    permissions ?? FakePhotoPermissions(),
  );
  addTearDown(profile.dispose);
  final auth = AuthNotifier(store ?? FakeSecureStore('fake-jwt-alice'));
  addTearDown(auth.dispose);
  await auth.load();
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsNotifier>.value(value: settings),
        ChangeNotifierProvider<AuthNotifier>.value(value: auth),
        ChangeNotifierProvider<ProfileNotifier>.value(value: profile),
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

Finder photoTile() => find.byKey(const Key('profilePhoto'));

Future<void> chooseGallery(WidgetTester tester) async {
  await tester.tap(photoTile());
  await tester.pumpAndSettle();
  await tester.tap(find.text('Галерея'));
}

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

  group('profile photo (R31)', () {
    testWidgets('no photo: "Не выбрано"; a tap opens the sheet', (
      tester,
    ) async {
      await pumpSettings(tester);
      expect(find.text('Не выбрано'), findsOneWidget);

      await tester.tap(photoTile());
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.text('Галерея'), findsOneWidget);
      expect(find.text('Удалить'), findsNothing, reason: 'nothing to delete');
    });

    testWidgets('Галерея picks a photo and saves its path (R32)', (
      tester,
    ) async {
      final picker = FakePhotoPicker(path: '/docs/profile.jpg');
      final (settings, _) = await pumpSettings(tester, picker: picker);

      await chooseGallery(tester);
      await tester.pumpAndSettle();

      expect(picker.callCount, 1);
      expect(settings.photoPath, '/docs/profile.jpg');
      expect(find.text('Нажмите, чтобы изменить'), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
    });

    testWidgets('Cancel in the picker: no message, nothing changes', (
      tester,
    ) async {
      final (settings, _) = await pumpSettings(
        tester,
        picker: FakePhotoPicker(), // null
      );

      await chooseGallery(tester);
      await tester.pumpAndSettle();

      expect(settings.photoPath, isNull);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('Удалить removes the photo', (tester) async {
      final (settings, _) = await pumpSettings(
        tester,
        values: {'photo_path': '/docs/profile.jpg'},
      );

      await tester.tap(photoTile());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Удалить'));
      await tester.pumpAndSettle();

      expect(settings.photoPath, isNull);
      expect(find.text('Не выбрано'), findsOneWidget);
    });

    testWidgets('denied: a SnackBar, no dialog', (tester) async {
      await pumpSettings(
        tester,
        permissions: FakePhotoPermissions(PermissionStatus.denied),
      );

      await chooseGallery(tester);
      await tester.pumpAndSettle();

      expect(find.text('Разрешите доступ к фото в настройках'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('restricted: a SnackBar', (tester) async {
      await pumpSettings(
        tester,
        permissions: FakePhotoPermissions(PermissionStatus.restricted),
      );

      await chooseGallery(tester);
      await tester.pumpAndSettle();

      expect(find.text('Недоступно на этом устройстве'), findsOneWidget);
    });

    testWidgets('permanentlyDenied: a dialog; Открыть настройки opens them', (
      tester,
    ) async {
      final permissions = FakePhotoPermissions(
        PermissionStatus.permanentlyDenied,
      );
      await pumpSettings(tester, permissions: permissions);

      await chooseGallery(tester);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Открыть настройки'), findsOneWidget);

      await tester.tap(find.text('Открыть настройки'));
      await tester.pumpAndSettle();

      expect(permissions.openSettingsCount, 1);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('permanentlyDenied: Отмена closes the dialog, no settings', (
      tester,
    ) async {
      final permissions = FakePhotoPermissions(
        PermissionStatus.permanentlyDenied,
      );
      await pumpSettings(tester, permissions: permissions);

      await chooseGallery(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();

      expect(permissions.openSettingsCount, 0);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('in flight: the tile is disabled with a spinner (R26)', (
      tester,
    ) async {
      final gate = Completer<void>();
      final picker = FakePhotoPicker(path: '/docs/profile.jpg', gate: gate);
      await pumpSettings(tester, picker: picker);

      await chooseGallery(tester);
      // Not pumpAndSettle: the spinner never settles. 500 ms closes the sheet.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      final tile = tester.widget<ListTile>(photoTile());
      expect(tile.enabled, isFalse);
      expect(tile.onTap, isNull);
      expect(
        find.descendant(
          of: photoTile(),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );

      await tester.tap(photoTile(), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(BottomSheet), findsNothing);
      expect(picker.callCount, 1);

      gate.complete();
      await tester.pumpAndSettle();
      expect(tester.widget<ListTile>(photoTile()).enabled, isTrue);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });
}
