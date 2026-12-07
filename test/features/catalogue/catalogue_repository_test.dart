import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meal_planner/core/api/api_client.dart';
import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/features/catalogue/fake_catalogue_repository.dart';
import 'package:meal_planner/features/catalogue/http_catalogue_repository.dart';
import 'package:meal_planner/features/catalogue/meal.dart';

http.Response jsonResponse(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

HttpCatalogueRepository buildRepo(
  Future<http.Response> Function(http.Request) handler,
) => HttpCatalogueRepository(
  ApiClient(
    MockClient(handler),
    host: 'mealdb.test',
    basePath: '/api/json/v1/1',
  ),
);

Map<String, dynamic> mealJson(String id, String name) => {
  'idMeal': id,
  'strMeal': name,
};

void main() {
  group('HttpCatalogueRepository.searchMeals', () {
    test('asks search.php?s= and returns the meals', () async {
      late http.Request seen;
      final repo = buildRepo((request) async {
        seen = request;
        return jsonResponse({
          'meals': [mealJson('1', 'Arrabiata'), mealJson('2', 'Soup')],
        });
      });

      final meals = await repo.searchMeals('arrabiata');

      expect(seen.url.host, 'mealdb.test');
      expect(seen.url.path, '/api/json/v1/1/search.php');
      expect(seen.url.queryParameters, {'s': 'arrabiata'});
      expect(meals.map((m) => m.name), ['Arrabiata', 'Soup']);
    });

    test('"meals": null means no match, an empty list', () async {
      final repo = buildRepo((_) async => jsonResponse({'meals': null}));

      expect(await repo.searchMeals('zzz'), isEmpty);
    });

    test('a wrong type inside a meal becomes BadResponseException', () async {
      final repo = buildRepo(
        (_) async => jsonResponse({
          'meals': [
            mealJson('1', 'Fine'),
            {'idMeal': '2', 'strMeal': 42},
          ],
        }),
      );

      await expectLater(
        repo.searchMeals('x'),
        throwsA(
          isA<BadResponseException>().having(
            (e) => e.message,
            'message',
            allOf(contains('meal'), contains('meals[1]')),
          ),
        ),
      );
    });

    test('a body that is not an object becomes BadResponseException', () async {
      final repo = buildRepo((_) async => jsonResponse([1, 2, 3]));

      await expectLater(
        repo.searchMeals('x'),
        throwsA(isA<BadResponseException>()),
      );
    });

    test('"meals" that is not a list becomes BadResponseException', () async {
      final repo = buildRepo((_) async => jsonResponse({'meals': 'oops'}));

      await expectLater(
        repo.searchMeals('x'),
        throwsA(
          isA<BadResponseException>().having(
            (e) => e.message,
            'message',
            contains('meal.meals'),
          ),
        ),
      );
    });

    test('a 500 is not swallowed', () async {
      final repo = buildRepo((_) async => http.Response('', 500));

      await expectLater(repo.searchMeals('x'), throwsA(isA<ServerException>()));
    });
  });

  group('HttpCatalogueRepository.getMealById', () {
    test('asks lookup.php?i= and returns the first meal', () async {
      late http.Request seen;
      final repo = buildRepo((request) async {
        seen = request;
        return jsonResponse({
          'meals': [mealJson('52772', 'Teriyaki')],
        });
      });

      final meal = await repo.getMealById('52772');

      expect(seen.url.path, '/api/json/v1/1/lookup.php');
      expect(seen.url.queryParameters, {'i': '52772'});
      expect(meal.id, '52772');
    });

    test('"meals": null becomes NotFoundException', () async {
      final repo = buildRepo((_) async => jsonResponse({'meals': null}));

      await expectLater(
        repo.getMealById('0'),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('an empty list becomes NotFoundException', () async {
      final repo = buildRepo((_) async => jsonResponse({'meals': []}));

      await expectLater(
        repo.getMealById('0'),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('a 404 from the server becomes NotFoundException', () async {
      final repo = buildRepo((_) async => http.Response('', 404));

      await expectLater(
        repo.getMealById('0'),
        throwsA(isA<NotFoundException>()),
      );
    });
  });

  group('FakeCatalogueRepository', () {
    const soup = Meal(id: '1', name: 'Tomato Soup');
    const pasta = Meal(id: '2', name: 'Arrabiata Pasta');
    const salad = Meal(id: '3', name: 'Greek salad');

    FakeCatalogueRepository build({
      ApiException? failWith,
      bool failOnce = false,
    }) => FakeCatalogueRepository(
      meals: [soup, pasta, salad],
      failWith: failWith,
      failOnce: failOnce,
    );

    test('filters by name, ignoring case', () async {
      expect(await build().searchMeals('SOUP'), [soup]);
      expect(await build().searchMeals('  arrabiata '), [pasta]);
    });

    test('keeps the seed order and returns [] for no match', () async {
      expect(await build().searchMeals('a'), [soup, pasta, salad]);
      expect(await build().searchMeals('zzz'), isEmpty);
    });

    test('is deterministic: the same call gives the same answer', () async {
      final repo = build();

      expect(await repo.searchMeals('a'), await repo.searchMeals('a'));
    });

    test('getMealById finds a meal or throws NotFoundException', () async {
      final repo = build();

      expect(await repo.getMealById('2'), pasta);
      await expectLater(
        repo.getMealById('99'),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('failWith makes every call fail', () async {
      final repo = build(failWith: const ServerException(503));

      await expectLater(repo.searchMeals('a'), throwsA(isA<ServerException>()));
      await expectLater(repo.getMealById('1'), throwsA(isA<ServerException>()));
    });

    test('failOnce fails the first call only', () async {
      final repo = build(
        failWith: const NoConnectionException(),
        failOnce: true,
      );

      await expectLater(
        repo.searchMeals('a'),
        throwsA(isA<NoConnectionException>()),
      );
      expect(await repo.searchMeals('a'), hasLength(3));
    });

    test('failOnDemand starts and stopFailing ends the failures', () async {
      final repo = build();

      expect(await repo.searchMeals('a'), isNotEmpty);
      repo.failOnDemand();
      await expectLater(
        repo.searchMeals('a'),
        throwsA(isA<NoConnectionException>()),
      );
      repo.stopFailing();
      expect(await repo.searchMeals('a'), isNotEmpty);
    });

    test('callCount counts failed calls too', () async {
      final repo = build(failWith: const NoConnectionException());

      await expectLater(
        repo.searchMeals('a'),
        throwsA(isA<NoConnectionException>()),
      );
      repo.stopFailing();
      await repo.searchMeals('a');

      expect(repo.callCount, 2);
    });
  });
}
