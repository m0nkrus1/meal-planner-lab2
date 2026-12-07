import 'package:flutter/material.dart';
import 'package:meal_planner/core/api/api_client.dart';
import 'package:meal_planner/core/api/secure_store.dart';
import 'package:meal_planner/core/dependencies.dart';
import 'package:meal_planner/features/catalogue/http_catalogue_repository.dart';

const _mealDbBasePath = '/api/json/v1/1';

/// The R9 guarantee lives here and is proved by test/core/dependencies_test:
/// the token leak is prevented at construction, not by convention.
Dependencies buildDependencies({
  required String mealDbHost,
  required String apiHost,
  SecureStore? storage,
  String collectionBasePath = '/api/v1',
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
  );
}

void main() {
  // ignore: unused_local_variable
  final deps = buildDependencies(
    mealDbHost: 'www.themealdb.com',
    apiHost: 'YOUR_MOCKAPI_HOST',
    storage: null,
  );
  runApp(Container());
}
