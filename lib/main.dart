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
          theme: _theme(_lightScheme),
          darkTheme: _theme(_darkScheme),
          home: AuthGate(deps: deps),
        ),
      ),
    );
  }
}

/// The accent. Used only where it should catch the eye: primary actions,
/// the selected chip and tab, focus rings. Never a background.
const _amber = Color(0xFFE6A566);

/// Dark: neutral graphite surfaces, set by hand. A scheme seeded from the
/// amber would tint every surface brown, so only the accent roles are warm.
final _darkScheme =
    ColorScheme.fromSeed(
      seedColor: _amber,
      brightness: Brightness.dark,
    ).copyWith(
      primary: _amber,
      onPrimary: const Color(0xFF2B1A07),
      primaryContainer: const Color(0xFF4A3520),
      onPrimaryContainer: const Color(0xFFFFDDB8),
      secondary: const Color(0xFFB9BDC6),
      onSecondary: const Color(0xFF1C1E22),
      secondaryContainer: const Color(0xFF3A3128),
      onSecondaryContainer: const Color(0xFFF2D3B0),
      tertiary: const Color(0xFF9FB8C9),
      surface: const Color(0xFF1C1E22),
      onSurface: const Color(0xFFE4E5E8),
      onSurfaceVariant: const Color(0xFFB4B8C0),
      surfaceDim: const Color(0xFF16181B),
      surfaceBright: const Color(0xFF3A3E46),
      surfaceContainerLowest: const Color(0xFF141619),
      surfaceContainerLow: const Color(0xFF202328),
      surfaceContainer: const Color(0xFF25282E),
      surfaceContainerHigh: const Color(0xFF2C2F36),
      surfaceContainerHighest: const Color(0xFF33373E),
      outline: const Color(0xFF6C717B),
      outlineVariant: const Color(0xFF3B3F47),
      inverseSurface: const Color(0xFFE4E5E8),
      onInverseSurface: const Color(0xFF1C1E22),
      inversePrimary: const Color(0xFF8A5A1E),
      // No warm overlay on elevated surfaces.
      surfaceTint: Colors.transparent,
    );

/// Light: the same idea on a neutral base. The amber is darkened for
/// primary, because #E6A566 on white is too faint for text and icons.
final _lightScheme = ColorScheme.fromSeed(seedColor: const Color(0xFF2C2C2E))
    .copyWith(
      primary: const Color(0xFF8A5A1E),
      onPrimary: Colors.white,
      primaryContainer: const Color(0xFFFBE3C8),
      onPrimaryContainer: const Color(0xFF2B1A07),
      secondaryContainer: const Color(0xFFF6E6D3),
      onSecondaryContainer: const Color(0xFF3A2610),
      surfaceTint: Colors.transparent,
    );

/// One place for the shared shapes, so light and dark only differ in colour.
/// Colours come from [scheme]: Theme.of(context) here would still be the
/// default theme, since this runs above the MaterialApp.
ThemeData _theme(ColorScheme scheme) {
  final rounded12 = BorderRadius.circular(12);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surfaceContainer,
      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerHigh,
      border: OutlineInputBorder(borderRadius: rounded12),
      enabledBorder: OutlineInputBorder(
        borderRadius: rounded12,
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: rounded12,
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: StadiumBorder(side: BorderSide(color: scheme.outlineVariant)),
      selectedColor: scheme.secondaryContainer,
      checkmarkColor: scheme.primary,
      showCheckmark: false,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      indicatorColor: scheme.secondaryContainer,
      surfaceTintColor: Colors.transparent,
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? scheme.primary : null,
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant),
  );
}
