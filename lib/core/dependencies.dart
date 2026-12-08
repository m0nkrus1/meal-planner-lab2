import 'package:meal_planner/core/api/api_client.dart';
import 'package:meal_planner/core/api/secure_store.dart';
import 'package:meal_planner/features/catalogue/catalogue_cache.dart';
import 'package:meal_planner/features/catalogue/catalogue_repository.dart';
import 'package:meal_planner/features/catalogue/http_catalogue_repository.dart';
import 'package:meal_planner/features/collection/http_meal_plan_repository.dart';
import 'package:meal_planner/features/collection/meal_plan_repository.dart';

/// Builds an [ApiClient]. Production uses [ApiClient.live]; tests pass a
/// factory around a MockClient, so this file never imports the http package (R10).
typedef ApiClientFactory = ApiClient Function({
  required String host,
  required String basePath,
  SecureStore? storage,
});

/// Everything the app wires up once, at start.
class Dependencies {
  const Dependencies({
    required this.catalogueApi,
    required this.collectionApi,
    required this.catalogueRepository,
    required this.catalogueCache,
    required this.collectionRepository,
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
}

const _mealDbBasePath = '/api/json/v1/1';

/// The R9 guarantee lives here and is proved by test/core/dependencies_test:
/// the token leak is prevented at construction, not by convention.
Dependencies buildDependencies({
  required String mealDbHost,
  required String apiHost,
  SecureStore? storage,
  String collectionBasePath = '',
  CatalogueCache? catalogueCache,
  ApiClientFactory createApiClient = ApiClient.live,
}) {
  final catalogueApi = createApiClient(
    host: mealDbHost,
    basePath: _mealDbBasePath,
  );
  final collectionApi = createApiClient(
    host: apiHost,
    basePath: collectionBasePath,
    storage: storage,
  );
  return Dependencies(
    catalogueApi: catalogueApi,
    collectionApi: collectionApi,
    catalogueRepository: HttpCatalogueRepository(catalogueApi),
    // The default finds the documents directory on first use (R32).
    catalogueCache: catalogueCache ?? CatalogueCache(),
    collectionRepository: HttpMealPlanRepository(collectionApi),
  );
}
