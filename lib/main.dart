import 'dart:async';

import 'package:flutter/material.dart';
import 'package:meal_planner/core/api/secure_store.dart';
import 'package:meal_planner/core/dependencies.dart';
import 'package:meal_planner/core/env.dart';
import 'package:meal_planner/core/storage/secure_storage.dart';
import 'package:meal_planner/features/auth/auth_gate.dart';
import 'package:meal_planner/features/auth/auth_notifier.dart';
import 'package:meal_planner/features/settings/settings_notifier.dart';
import 'package:provider/provider.dart';

/// Composition root: the one place that wires the app together (R19).
/// The same [SecureStorage] goes to ApiClient (it adds the Bearer header, R9)
/// and to AuthNotifier (it writes and deletes the token, R29).
///
/// R20: the settings are read BEFORE runApp, so the first frame already has
/// the saved theme (no light flash before dark).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await SettingsNotifier.create();
  final storage = SecureStorage();
  final env = Env.fromEnvironment(); // R41: the hosts come from the build
  final deps = buildDependencies(
    mealDbHost: env.mealDbHost,
    apiHost: env.mockApiHost,
    storage: storage,
  );
  runApp(MealPlannerApp(deps: deps, storage: storage, settings: settings));
}

class MealPlannerApp extends StatelessWidget {
  const MealPlannerApp({
    required this.deps,
    required this.storage,
    required this.settings,
    super.key,
  });

  final Dependencies deps;
  final SecureStore storage;

  /// Already loaded (R20). Created outside, so `.value`: the app does not own
  /// it and does not dispose it.
  final SettingsNotifier settings;

  @override
  Widget build(BuildContext context) {
    // Both notifiers sit above the MaterialApp, so every route can find them.
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsNotifier>.value(value: settings),
        ChangeNotifierProvider(
          create: (_) {
            final auth = AuthNotifier(storage);
            unawaited(auth.load()); // reads the token; AuthGate shows a loader
            return auth;
          },
        ),
      ],
      // Builder: a context below the providers. select: only a theme change
      // rebuilds the MaterialApp, not a filter change.
      child: Builder(
        builder: (context) => MaterialApp(
          title: 'Meal Planner',
          themeMode: context.select<SettingsNotifier, ThemeMode>(
            (s) => s.themeMode,
          ),
          theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.green),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorSchemeSeed: Colors.green,
            brightness: Brightness.dark,
          ),
          home: AuthGate(deps: deps),
        ),
      ),
    );
  }
}
