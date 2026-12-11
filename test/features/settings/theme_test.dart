import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/settings/settings_notifier.dart';
import 'package:meal_planner/main.dart';

import '../../core/api/fake_secure_store.dart';
import '../../core/fake_dependencies.dart';
import '../auth/loaded_auth.dart';
import 'fake_settings.dart';

Future<void> pumpApp(WidgetTester tester, SettingsNotifier settings) {
  return tester.pumpWidget(
    MealPlannerApp(
      deps: fakeDependencies(),
      auth: loadedAuth(FakeSecureStore('fake-jwt-alice')),
      settings: settings,
    ),
  );
}

ThemeMode appThemeMode(WidgetTester tester) =>
    tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode ??
    ThemeMode.system;

Brightness brightnessOf(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(Scaffold).first)).brightness;

void main() {
  testWidgets('a stored dark theme is dark on the very first frame (R20)', (
    tester,
  ) async {
    final settings = await fakeSettings({'theme_mode': 2});

    await pumpApp(tester, settings); // one frame, nothing settled yet

    expect(appThemeMode(tester), ThemeMode.dark);
    expect(brightnessOf(tester), Brightness.dark);
  });

  testWidgets('a stored light theme is light on the first frame', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    final settings = await fakeSettings({'theme_mode': 1});

    await pumpApp(tester, settings);

    expect(appThemeMode(tester), ThemeMode.light);
    expect(brightnessOf(tester), Brightness.light);
  });

  testWidgets('the switch in Settings rebuilds the MaterialApp', (
    tester,
  ) async {
    final settings = await fakeSettings({'theme_mode': 1});
    await pumpApp(tester, settings);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Настройки'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Тёмная тема'));
    await tester.pumpAndSettle();

    expect(appThemeMode(tester), ThemeMode.dark);
    expect(brightnessOf(tester), Brightness.dark);
  });
}
