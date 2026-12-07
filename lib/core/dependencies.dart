import 'package:meal_planner/core/api/api_client.dart';
import 'package:meal_planner/core/api/secure_store.dart';
import 'package:meal_planner/features/catalogue/catalogue_repository.dart';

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
  });

  /// TheMealDB. Built WITHOUT a SecureStore: it cannot send our token.
  final ApiClient catalogueApi;

  /// MockAPI.io. Built WITH the SecureStore: every request carries the token.
  final ApiClient collectionApi;

  final CatalogueRepository catalogueRepository;
}
