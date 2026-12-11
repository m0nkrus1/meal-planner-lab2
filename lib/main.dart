import 'dart:async';

import 'package:flutter/material.dart';
import 'package:meal_planner/core/api/api_client.dart';
import 'package:meal_planner/core/api/secure_store.dart';
import 'package:meal_planner/core/dependencies.dart';
import 'package:meal_planner/core/env.dart';
import 'package:meal_planner/core/storage/secure_storage.dart';
import 'package:meal_planner/fake_seed.dart';
import 'package:meal_planner/features/auth/auth_gate.dart';
import 'package:meal_planner/features/auth/auth_notifier.dart';
import 'package:meal_planner/features/catalogue/catalogue_cache.dart';
import 'package:meal_planner/features/catalogue/fake_catalogue_repository.dart';
import 'package:meal_planner/features/catalogue/http_catalogue_repository.dart';
import 'package:meal_planner/features/collection/fake_meal_plan_repository.dart';
import 'package:meal_planner/features/collection/http_meal_plan_repository.dart';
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
  // Built before the clients (like settings): the collection client signs it
  // out on a 401 (F3). load() reads the token; AuthGate shows a loader.
  final auth = AuthNotifier(storage);
  unawaited(auth.load());
  final deps = buildDependencies(
    mealDbHost: env.mealDbHost,
    apiHost: env.mockApiHost,
    storage: storage,
    auth: auth,
    useFakes: env.useFakes, // F11: --dart-define=USE_FAKES=true, no network
  );
  runApp(MealPlannerApp(deps: deps, auth: auth, settings: settings));
}

const _mealDbBasePath = '/api/json/v1/1';

/// The R9 guarantee lives here and is proved by test/core/dependencies_test:
/// it lives in the composition root, so lib/core does not build features (R19);
/// the token leak is prevented at construction, not by convention.
///
/// [auth] (F3): a 401 from the collection client calls [AuthNotifier.signOut],
/// so AuthGate shows the login screen. The catalogue client never signs out:
/// it is a third-party host and does not see our token.
///
/// [useFakes] (F11, `--dart-define=USE_FAKES=true`): both repositories are
/// the in-memory fakes with seed data. The clients are still built (so the
/// R9 wiring is the same) but nothing calls them: no request leaves the app.
Dependencies buildDependencies({
  required String mealDbHost,
  required String apiHost,
  SecureStore? storage,
  AuthNotifier? auth,
  String collectionBasePath = '',
  CatalogueCache? catalogueCache,
  ApiClientFactory createApiClient = ApiClient.live,
  bool useFakes = false,
}) {
  final catalogueApi = createApiClient(
    host: mealDbHost,
    basePath: _mealDbBasePath,
  );
  final collectionApi = createApiClient(
    host: apiHost,
    basePath: collectionBasePath,
    storage: storage,
    onUnauthorized: auth == null ? null : () => unawaited(auth.signOut()),
  );
  return Dependencies(
    catalogueApi: catalogueApi,
    collectionApi: collectionApi,
    catalogueRepository: useFakes
        ? FakeCatalogueRepository(meals: fakeMeals)
        : HttpCatalogueRepository(catalogueApi),
    // The default finds the documents directory on first use (R32).
    catalogueCache: catalogueCache ?? CatalogueCache(),
    collectionRepository: useFakes
        ? FakeMealPlanRepository(plans: fakePlans())
        : HttpMealPlanRepository(collectionApi),
    authNotifier: auth,
  );
}

class MealPlannerApp extends StatelessWidget {
  const MealPlannerApp({
    required this.deps,
    required this.auth,
    required this.settings,
    super.key,
  });

  final Dependencies deps;

  /// Created in main, before buildDependencies (F3), so `.value` too.
  final AuthNotifier auth;

  /// Already loaded (R20). Created outside, so `.value`: the app does not own
  /// it and does not dispose it.
  final SettingsNotifier settings;

  @override
  Widget build(BuildContext context) {
    // Both notifiers sit above the MaterialApp, so every route can find them.
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SettingsNotifier>.value(value: settings),
        ChangeNotifierProvider<AuthNotifier>.value(value: auth),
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
