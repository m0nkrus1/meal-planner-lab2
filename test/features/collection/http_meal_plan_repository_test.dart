import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meal_planner/core/api/api_client.dart';
import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/features/collection/http_meal_plan_repository.dart';
import 'package:meal_planner/features/collection/meal_plan.dart';

http.Response jsonResponse(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

HttpMealPlanRepository buildRepo(
  Future<http.Response> Function(http.Request) handler,
) => HttpMealPlanRepository(
  ApiClient(MockClient(handler), host: 'mock.test', basePath: '/api/v1'),
);

Map<String, dynamic> planJson({String id = '1', String recipe = 'Soup'}) => {
  'id': id,
  'recipeId': '52772',
  'recipe': recipe,
  'day': '2026-12-05',
  'servings': 2,
  'done': false,
  'notes': null,
  'rating': null,
};

MealPlan newPlan({String? id}) => MealPlan(
  id: id,
  recipeId: '52772',
  recipe: 'Soup',
  day: DateTime(2026, 12, 5),
  servings: 2,
  done: false,
);

void main() {
  group('getAll', () {
    test('GET /meal-plans and parses the list', () async {
      late http.Request seen;
      final repo = buildRepo((request) async {
        seen = request;
        return jsonResponse([planJson(), planJson(id: '2', recipe: 'Pasta')]);
      });

      final plans = await repo.getAll();

      expect(seen.method, 'GET');
      expect(seen.url.host, 'mock.test');
      expect(seen.url.path, '/api/v1/meat-plans');
      expect(plans.map((p) => p.recipe), ['Soup', 'Pasta']);
      expect(plans.first.day, DateTime(2026, 12, 5));
    });

    test('an empty array is an empty list', () async {
      final repo = buildRepo((_) async => jsonResponse([]));

      expect(await repo.getAll(), isEmpty);
    });

    test('an empty body (null) is an empty list', () async {
      final repo = buildRepo((_) async => http.Response('', 200));

      expect(await repo.getAll(), isEmpty);
    });

    test('a body that is not a list becomes BadResponseException', () async {
      final repo = buildRepo((_) async => jsonResponse({'a': 1}));

      await expectLater(repo.getAll(), throwsA(isA<BadResponseException>()));
    });

    test('a wrong type in fromJson names the resource and the place', () async {
      final repo = buildRepo(
        (_) async =>
            jsonResponse([planJson(), planJson(id: '2')..['servings'] = 'two']),
      );

      await expectLater(
        repo.getAll(),
        throwsA(
          isA<BadResponseException>().having(
            (e) => e.message,
            'message',
            allOf(contains('meal_plan'), contains('items[1]')),
          ),
        ),
      );
    });

    test('a 500 is not swallowed', () async {
      final repo = buildRepo((_) async => http.Response('', 500));

      await expectLater(repo.getAll(), throwsA(isA<ServerException>()));
    });
  });

  group('getById', () {
    test('GET /meal-plans/:id and parses one plan', () async {
      late http.Request seen;
      final repo = buildRepo((request) async {
        seen = request;
        return jsonResponse(planJson(id: '7'));
      });

      final plan = await repo.getById('7');

      expect(seen.method, 'GET');
      expect(seen.url.path, '/api/v1/meat-plans/7');
      expect(plan.id, '7');
    });

    test('a 404 becomes NotFoundException', () async {
      final repo = buildRepo((_) async => http.Response('', 404));

      await expectLater(repo.getById('9'), throwsA(isA<NotFoundException>()));
    });
  });

  group('create', () {
    test(
      'POST /meal-plans with a JSON body and no id; 201 returns the plan',
      () async {
        late http.Request seen;
        final repo = buildRepo((request) async {
          seen = request;
          return jsonResponse(planJson(id: '9'), 201);
        });

        final created = await repo.create(newPlan());

        expect(seen.method, 'POST');
        expect(seen.url.path, '/api/v1/meat-plans');
        expect(seen.headers['Content-Type'], contains('application/json'));
        final sent = jsonDecode(seen.body) as Map<String, dynamic>;
        expect(sent.containsKey('id'), isFalse);
        expect(sent['recipe'], 'Soup');
        expect(sent['day'], '2026-12-05');
        expect(created.id, '9');
      },
    );

    test('never sends an id, even if the plan has one', () async {
      late http.Request seen;
      final repo = buildRepo((request) async {
        seen = request;
        return jsonResponse(planJson(id: '10'), 201);
      });

      await repo.create(newPlan(id: 'old'));

      final sent = jsonDecode(seen.body) as Map<String, dynamic>;
      expect(sent.containsKey('id'), isFalse);
    });
  });

  group('update', () {
    test('PUT /meal-plans/:id with the whole plan; 200 returns it', () async {
      late http.Request seen;
      final repo = buildRepo((request) async {
        seen = request;
        return jsonResponse(planJson(recipe: 'Changed'));
      });

      final updated = await repo.update(newPlan(id: '1'));

      expect(seen.method, 'PUT');
      expect(seen.url.path, '/api/v1/meat-plans/1');
      expect(seen.headers['Content-Type'], contains('application/json'));
      expect((jsonDecode(seen.body) as Map<String, dynamic>)['id'], '1');
      expect(updated.recipe, 'Changed');
    });

    test('a plan without an id is a programming error', () async {
      final repo = buildRepo((_) async => jsonResponse(planJson()));

      await expectLater(repo.update(newPlan()), throwsA(isA<ArgumentError>()));
    });
  });

  group('delete', () {
    test('DELETE /meal-plans/:id accepts 200 with a body', () async {
      late http.Request seen;
      final repo = buildRepo((request) async {
        seen = request;
        return jsonResponse(planJson());
      });

      await repo.delete('1');

      expect(seen.method, 'DELETE');
      expect(seen.url.path, '/api/v1/meat-plans/1');
    });

    test('DELETE accepts 204 with an empty body', () async {
      final repo = buildRepo((_) async => http.Response('', 204));

      await expectLater(repo.delete('1'), completes);
    });

    test('a 404 becomes NotFoundException', () async {
      final repo = buildRepo((_) async => http.Response('', 404));

      await expectLater(repo.delete('1'), throwsA(isA<NotFoundException>()));
    });
  });
}
