import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meal_planner/core/api/api_client.dart';
import 'package:meal_planner/core/api/secure_store.dart';
import 'package:meal_planner/core/dependencies.dart';
import 'package:meal_planner/features/catalogue/catalogue_cache.dart';

import 'api/fake_secure_store.dart';

const mealDbHost = 'mealdb.test';
const apiHost = 'mock.test';

/// Builds the real wiring, but every client talks to a MockClient that
/// records the requests it receives.
Dependencies build(
  List<http.Request> seen, {
  SecureStore? storage,
  String body = '{"meals": null}',
  CatalogueCache? catalogueCache,
}) => buildDependencies(
  mealDbHost: mealDbHost,
  apiHost: apiHost,
  storage: storage,
  catalogueCache: catalogueCache,
  createApiClient:
      ({
        required String host,
        required String basePath,
        SecureStore? storage,
      }) => ApiClient(
        MockClient((request) async {
          seen.add(request);
          return http.Response(
            body,
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
        host: host,
        basePath: basePath,
        storage: storage,
      ),
);

Future<void> callAllMethods(ApiClient api) async {
  await api.get('/x');
  await api.post('/x', body: {'a': 1});
  await api.put('/x', body: {'a': 1});
  await api.delete('/x');
}

void main() {
  group('catalogue client (R9)', () {
    test(
      'never sends Authorization, on any method, even if a token exists',
      () async {
        final seen = <http.Request>[];
        final deps = build(seen, storage: FakeSecureStore('secret'));

        await callAllMethods(deps.catalogueApi);

        expect(seen.map((r) => r.method), ['GET', 'POST', 'PUT', 'DELETE']);
        expect(
          seen.any((r) => r.headers.containsKey('Authorization')),
          isFalse,
        );
      },
    );

    test('the catalogue repository does not leak the token either', () async {
      final seen = <http.Request>[];
      final deps = build(seen, storage: FakeSecureStore('secret'));

      await deps.catalogueRepository.searchMeals('arrabiata');

      expect(seen, hasLength(1));
      expect(seen.single.url.host, mealDbHost);
      expect(seen.single.url.path, '/api/json/v1/1/search.php');
      expect(seen.single.headers.containsKey('Authorization'), isFalse);
    });

    test('talks to the TheMealDB host and path prefix', () async {
      final seen = <http.Request>[];
      final deps = build(seen);

      await deps.catalogueApi.get('/x');

      expect(seen.single.url.host, mealDbHost);
      expect(seen.single.url.path, '/api/json/v1/1/x');
    });
  });

  group('collection client', () {
    test('sends the Bearer token on every method', () async {
      final seen = <http.Request>[];
      final deps = build(seen, storage: FakeSecureStore('secret'));

      await callAllMethods(deps.collectionApi);

      expect(seen, hasLength(4));
      expect(
        seen.map((r) => r.headers['Authorization']),
        everyElement('Bearer secret'),
      );
    });

    test('talks to the mock API host and path prefix', () async {
      final seen = <http.Request>[];
      final deps = build(seen, storage: FakeSecureStore('secret'));

      await deps.collectionApi.get('/x');

      expect(seen.single.url.host, apiHost);
      expect(seen.single.url.path, '/x');
    });

    test(
      'the collection repository sends the token to the mock host',
      () async {
        final seen = <http.Request>[];
        final deps = build(
          seen,
          storage: FakeSecureStore('secret'),
          body: '[]',
        );

        expect(await deps.collectionRepository.getAll(), isEmpty);

        expect(seen.single.url.host, apiHost);
        expect(seen.single.url.path, '/meat-plans');
        expect(seen.single.headers['Authorization'], 'Bearer secret');
      },
    );
  });

  group('catalogue cache (R30)', () {
    test('Dependencies has a CatalogueCache by default', () {
      final deps = build([]);

      expect(deps.catalogueCache, isA<CatalogueCache>());
    });

    test('a cache passed in is the one used', () {
      final cache = CatalogueCache(Directory.systemTemp);

      final deps = build([], catalogueCache: cache);

      expect(deps.catalogueCache, same(cache));
    });
  });
}
