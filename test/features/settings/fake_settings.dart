import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/settings/settings_notifier.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A loaded [SettingsNotifier] over in-memory SharedPreferences, disposed at
/// the end of the test. [values] is what the "disk" holds at start, e.g.
/// `{'theme_mode': 2}`.
Future<SettingsNotifier> fakeSettings([
  Map<String, Object> values = const {},
]) async {
  SharedPreferences.setMockInitialValues(values);
  final settings = await SettingsNotifier.create();
  addTearDown(settings.dispose);
  return settings;
}
