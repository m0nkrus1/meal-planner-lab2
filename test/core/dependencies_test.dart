import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meal_planner/core/api/api_client.dart';
import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/core/api/secure_store.dart';
import 'package:meal_planner/core/dependencies.dart';
import 'package:meal_planner/main.dart';
import 'package:meal_planner/fake_seed.dart';
import 'package:meal_planner/features/auth/auth_notifier.dart';
import 'package:meal_planner/features/auth/auth_state.dart';
import 'package:meal_planner/features/catalogue/catalogue_cache.dart';
import 'package:meal_planner/features/catalogue/fake_catalogue_repository.dart';
import 'package:meal_planner/features/catalogue/http_catalogue_repository.dart';
import 'package:meal_planner/features/collection/fake_meal_plan_repository.dart';
import 'package:meal_planner/features/collection/http_meal_plan_repository.dart';
import 'package:meal_planner/features/collection/meal_plan.dart';

import 'api/fake_secure_store.dart';

const mealDbHost = 'mealdb.test';
const apiHost = 'mock.test';

/// Builds the real wiring, but every client talks to a MockClient that
/// records the requests it receives.
Dependencies build(
  List<http.Request> seen, {
  SecureStore? storage,
  String body = '{"meals": null}',
  int status = 200,
  AuthNotifier? auth,
  CatalogueCache? catalogueCache,
  bool useFakes = false,
}) => buildDependencies(
  useFakes: useFakes,
  auth: auth,
  mealDbHost: mealDbHost,
  apiHost: apiHost,
  storage: storage,
  catalogueCache: catalogueCache,
  createApiClient:
      ({
        required String host,
        required String basePath,
        SecureStore? storage,
        void Function()? onUnauthorized,
      }) => ApiClient(
        MockClient((request) async {
          seen.add(request);
          return http.Response(
            body,
            status,
            headers: {'content-type': 'application/json'},
          );
        }),
        host: host,
        basePath: basePath,
        storage: storage,
        onUnauthorized: onUnauthorized,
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

  group('401 signs out (F3)', () {
    Future<(FakeSecureStore, AuthNotifier)> signedIn() async {
      final store = FakeSecureStore('secret');
      final auth = AuthNotifier(store);
      addTearDown(auth.dispose);
      await auth.load();
      return (store, auth);
    }

    test('a 401 from the collection client signs the user out', () async {
      final (store, auth) = await signedIn();
      final deps = build([], storage: store, auth: auth, status: 401);

      await expectLater(
        deps.collectionApi.get('/x'),
        throwsA(isA<UnauthorizedException>()),
      );
      await pumpEventQueue(); // signOut runs unawaited

      expect(auth.state, isA<AuthSignedOut>());
      expect(store.token, isNull);
      expect(deps.authNotifier, same(auth));
    });

    test('a 401 from the catalogue client does not sign out (R9)', () async {
      final (store, auth) = await signedIn();
      final deps = build([], storage: store, auth: auth, status: 401);

      await expectLater(
        deps.catalogueApi.get('/x'),
        throwsA(isA<UnauthorizedException>()),
      );
      await pumpEventQueue();

      expect(auth.state, isA<AuthSignedIn>());
      expect(store.token, 'secret');
    });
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

  group('USE_FAKES (F11)', () {
    test('by default both repositories are the HTTP ones', () {
      final deps = build([]);

      expect(deps.catalogueRepository, isA<HttpCatalogueRepository>());
      expect(deps.collectionRepository, isA<HttpMealPlanRepository>());
    });

    test('useFakes: both repositories are fakes with seed data', () {
      final deps = build([], useFakes: true);

      expect(deps.catalogueRepository, isA<FakeCatalogueRepository>());
      expect(deps.collectionRepository, isA<FakeMealPlanRepository>());
    });

    test('useFakes: the whole main flow sends no HTTP request', () async {
      final seen = <http.Request>[];
      final deps = build(
        seen,
        storage: FakeSecureStore('secret'),
        useFakes: true,
      );

      final all = await deps.catalogueRepository.searchMeals('');
      expect(all, fakeMeals);
      final found = await deps.catalogueRepository.searchMeals('teriyaki');
      expect(found.map((m) => m.name), [
        'Teriyaki Chicken Casserole',
        'Honey Teriyaki Salmon',
      ]);
      final meal = await deps.catalogueRepository.getMealById('52771');
      expect(meal.ingredients, isNotEmpty);

      final plans = await deps.collectionRepository.getAll();
      expect(plans, hasLength(3));
      final created = await deps.collectionRepository.create(
        MealPlan(
          recipeId: meal.id,
          recipe: meal.name,
          day: DateTime(2026, 12, 11),
          servings: 2,
          done: false,
        ),
      );
      final id = created.id;
      expect(id, isNotNull);
      await deps.collectionRepository.update(created.copyWith(done: true));
      await deps.collectionRepository.delete(id ?? '');
      expect(await deps.collectionRepository.getAll(), hasLength(3));

      expect(seen, isEmpty);
    });
  });
}
