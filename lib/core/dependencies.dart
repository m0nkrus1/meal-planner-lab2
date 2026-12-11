import 'package:meal_planner/core/api/api_client.dart';
import 'package:meal_planner/core/api/secure_store.dart';
import 'package:meal_planner/features/auth/auth_notifier.dart';
import 'package:meal_planner/features/catalogue/catalogue_cache.dart';
import 'package:meal_planner/features/catalogue/catalogue_repository.dart';
import 'package:meal_planner/features/collection/meal_plan_repository.dart';

/// Builds an [ApiClient]. Production uses [ApiClient.live]; tests pass a
/// factory around a MockClient, so this file never imports the http package (R10).
typedef ApiClientFactory = ApiClient Function({
  required String host,
  required String basePath,
  SecureStore? storage,
  void Function()? onUnauthorized,
});

/// Everything the app wires up once, at start. Built only by
/// `buildDependencies` in lib/main.dart, the composition root (R19).
class Dependencies {
  const Dependencies({
    required this.catalogueApi,
    required this.collectionApi,
    required this.catalogueRepository,
    required this.catalogueCache,
    required this.collectionRepository,
    this.authNotifier,
  });

  /// TheMealDB. Built WITHOUT a SecureStore: it cannot send our token.
  final ApiClient catalogueApi;

  /// MockAPI.io. Built WITH the SecureStore: every request carries the token.
  final ApiClient collectionApi;

  final CatalogueRepository catalogueRepository;

  /// The offline copy of the last catalogue result (R30, R32).
  final CatalogueCache catalogueCache;

  /// The user's collection, over [collectionApi].
  final MealPlanRepository collectionRepository;

  /// The notifier the collection client signs out on a 401 (F3). Nullable
  /// for now: tests that build their own Dependencies leave it out.
  final AuthNotifier? authNotifier;
}
