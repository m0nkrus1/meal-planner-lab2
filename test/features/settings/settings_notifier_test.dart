import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/settings/settings_notifier.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A notifier over fresh in-memory prefs, NOT loaded yet.
Future<(SettingsNotifier, SharedPreferences)> build([
  Map<String, Object> values = const {},
]) async {
  SharedPreferences.setMockInitialValues(values);
  final prefs = await SharedPreferences.getInstance();
  final notifier = SettingsNotifier(prefs);
  addTearDown(notifier.dispose);
  return (notifier, prefs);
}

void main() {
  group('load', () {
    test('nothing stored: system theme, no filter, no photo', () async {
      final (notifier, _) = await build();

      await notifier.load();

      expect(notifier.themeMode, ThemeMode.system);
      expect(notifier.defaultFilter, isNull);
      expect(notifier.photoPath, isNull);
    });

    test('reads the stored values', () async {
      final (notifier, _) = await build({
        'theme_mode': 2,
        'default_filter': 'done',
        'photo_path': '/tmp/me.jpg',
      });

      await notifier.load();

      expect(notifier.themeMode, ThemeMode.dark);
      expect(notifier.defaultFilter, 'done');
      expect(notifier.photoPath, '/tmp/me.jpg');
    });

    test('theme codes: 0 system, 1 light, 2 dark', () async {
      for (final (code, mode) in [
        (0, ThemeMode.system),
        (1, ThemeMode.light),
        (2, ThemeMode.dark),
      ]) {
        final (notifier, _) = await build({'theme_mode': code});
        await notifier.load();
        expect(notifier.themeMode, mode, reason: 'code $code');
      }
    });

    test('unknown stored values fall back to the defaults', () async {
      final (notifier, _) = await build({
        'theme_mode': 7,
        'default_filter': 'eaten',
      });

      await notifier.load();

      expect(notifier.themeMode, ThemeMode.system);
      expect(notifier.defaultFilter, isNull);
    });

    test('notifies its listeners', () async {
      final (notifier, _) = await build({'theme_mode': 2});
      var calls = 0;
      notifier.addListener(() => calls++);

      await notifier.load();

      expect(calls, 1);
    });
  });

  group('setThemeMode', () {
    test('saves the code and notifies', () async {
      final (notifier, prefs) = await build();
      await notifier.load();
      var calls = 0;
      notifier.addListener(() => calls++);

      notifier.setThemeMode(ThemeMode.dark);

      expect(notifier.themeMode, ThemeMode.dark);
      expect(prefs.getInt('theme_mode'), 2);
      expect(calls, 1);
    });

    test('survives a restart: a new notifier loads it', () async {
      final (notifier, prefs) = await build();
      notifier.setThemeMode(ThemeMode.light);

      final restarted = SettingsNotifier(prefs);
      addTearDown(restarted.dispose);
      await restarted.load();

      expect(restarted.themeMode, ThemeMode.light);
    });

    test('the same mode again does not notify', () async {
      final (notifier, _) = await build({'theme_mode': 2});
      await notifier.load();
      var calls = 0;
      notifier.addListener(() => calls++);

      notifier.setThemeMode(ThemeMode.dark);

      expect(calls, 0);
    });
  });

  group('setDefaultFilter', () {
    test('saves the filter and notifies', () async {
      final (notifier, prefs) = await build();
      var calls = 0;
      notifier.addListener(() => calls++);

      notifier.setDefaultFilter('overdue');

      expect(notifier.defaultFilter, 'overdue');
      expect(prefs.getString('default_filter'), 'overdue');
      expect(calls, 1);
    });

    test('null removes the key (all plans)', () async {
      final (notifier, prefs) = await build({'default_filter': 'done'});
      await notifier.load();

      notifier.setDefaultFilter(null);

      expect(notifier.defaultFilter, isNull);
      expect(prefs.containsKey('default_filter'), isFalse);
    });

    test('an unknown filter is an ArgumentError, nothing saved', () async {
      final (notifier, prefs) = await build();

      expect(() => notifier.setDefaultFilter('eaten'), throwsArgumentError);
      expect(notifier.defaultFilter, isNull);
      expect(prefs.containsKey('default_filter'), isFalse);
    });
  });

  group('setPhotoPath', () {
    test('saves the path and notifies; null removes it', () async {
      final (notifier, prefs) = await build();
      var calls = 0;
      notifier.addListener(() => calls++);

      notifier.setPhotoPath('/tmp/me.jpg');
      expect(prefs.getString('photo_path'), '/tmp/me.jpg');

      notifier.setPhotoPath(null);
      expect(prefs.containsKey('photo_path'), isFalse);
      expect(notifier.photoPath, isNull);
      expect(calls, 2);
    });
  });

  test(
    'create() returns a notifier with the stored values loaded (R20)',
    () async {
      SharedPreferences.setMockInitialValues({
        'theme_mode': 2,
        'default_filter': 'planned',
      });

      final notifier = await SettingsNotifier.create();
      addTearDown(notifier.dispose);

      expect(notifier.themeMode, ThemeMode.dark);
      expect(notifier.defaultFilter, 'planned');
    },
  );
}
