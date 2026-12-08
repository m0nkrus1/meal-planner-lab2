import 'dart:async';

import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter/foundation.dart';
import 'package:meal_planner/features/collection/meal_status.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The user's preferences, kept in SharedPreferences (R17: no BuildContext,
/// no navigation, no SnackBar here).
///
/// main.dart builds it with [create] and awaits it BEFORE runApp (R20), so the
/// first frame already has the right theme: no light flash before dark.
///
/// No disposed flag (R12): load() runs before any listener exists, and the
/// setters change the state synchronously; the disk write finishes on its own.
class SettingsNotifier extends ChangeNotifier {
  SettingsNotifier(this._prefs);

  static const themeModeKey = 'theme_mode';
  static const defaultFilterKey = 'default_filter';
  static const photoPathKey = 'photo_path';

  /// What 'theme_mode' stores: 0 = system, 1 = light, 2 = dark.
  static const _themeCodes = {
    ThemeMode.system: 0,
    ThemeMode.light: 1,
    ThemeMode.dark: 2,
  };

  /// The filters the collection understands: the MealStatus names.
  static final filters = [for (final s in MealStatus.values) s.name];

  final SharedPreferences _prefs;

  ThemeMode _themeMode = ThemeMode.system;
  String? _defaultFilter;
  String? _photoPath;

  ThemeMode get themeMode => _themeMode;

  /// A MealStatus name, or null for "all plans".
  String? get defaultFilter => _defaultFilter;

  /// Used by step 6e (profile photo).
  String? get photoPath => _photoPath;

  /// Reads the stored values. A missing or unknown value means the default,
  /// so an old or corrupted file can never break the settings screen.
  static Future<SettingsNotifier> create() async {
    final prefs = await SharedPreferences.getInstance();
    final settings = SettingsNotifier(prefs);
    await settings.load();
    return settings;
  }

  Future<void> load() async {
    final code = _prefs.getInt(themeModeKey);
    _themeMode = _themeCodes.entries
        .firstWhere(
          (e) => e.value == code,
          orElse: () => const MapEntry(ThemeMode.system, 0),
        )
        .key;
    final filter = _prefs.getString(defaultFilterKey);
    _defaultFilter = filters.contains(filter) ? filter : null;
    _photoPath = _prefs.getString(photoPathKey);
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    unawaited(_prefs.setInt(themeModeKey, _themeCodes[mode] ?? 0));
  }

  /// [filter] must be null or one of [filters].
  void setDefaultFilter(String? filter) {
    if (filter != null && !filters.contains(filter)) {
      throw ArgumentError.value(filter, 'filter', 'unknown filter');
    }
    if (filter == _defaultFilter) return;
    _defaultFilter = filter;
    notifyListeners();
    unawaited(
      filter == null
          ? _prefs.remove(defaultFilterKey)
          : _prefs.setString(defaultFilterKey, filter),
    );
  }

  void setPhotoPath(String? path) {
    if (path == _photoPath) return;
    _photoPath = path;
    notifyListeners();
    unawaited(
      path == null
          ? _prefs.remove(photoPathKey)
          : _prefs.setString(photoPathKey, path),
    );
  }
}
