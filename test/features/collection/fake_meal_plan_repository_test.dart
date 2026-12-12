import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/features/collection/fake_meal_plan_repository.dart';
import 'package:meal_planner/features/collection/meal_plan.dart';

MealPlan plan(String id, String recipe) => MealPlan(
  id: id,
  recipeId: '1',
  recipe: recipe,
  day: DateTime(2026, 12, 5),
  servings: 2,
  done: false,
);

MealPlan draft(String recipe) => MealPlan(
  recipeId: '1',
  recipe: recipe,
  day: DateTime(2026, 12, 5),
  servings: 2,
  done: false,
);

void main() {
  FakeMealPlanRepository build({
    ApiException? failWith,
    bool failOnce = false,
  }) => FakeMealPlanRepository(
    plans: [plan('a', 'Soup'), plan('b', 'Pasta')],
    failWith: failWith,
    failOnce: failOnce,
  );

  group('CRUD in memory', () {
    test('getAll returns the seed in order, as a copy', () async {
      final repo = build();

      final first = await repo.getAll();
      first.clear();

      expect((await repo.getAll()).map((p) => p.id), ['a', 'b']);
    });

    test('getById finds a plan or throws NotFoundException', () async {
      final repo = build();

      expect((await repo.getById('b')).recipe, 'Pasta');
      await expectLater(repo.getById('zzz'), throwsA(isA<NotFoundException>()));
    });

    test('create assigns fake-1, fake-2, ... and stores the plan', () async {
      final repo = build();

      final first = await repo.create(draft('Salad'));
      final second = await repo.create(draft('Curry'));

      expect(first.id, 'fake-1');
      expect(second.id, 'fake-2');
      expect((await repo.getAll()).map((p) => p.recipe), [
        'Soup',
        'Pasta',
        'Salad',
        'Curry',
      ]);
    });

    test('update replaces the plan with the same id', () async {
      final repo = build();

      await repo.update(plan('a', 'Changed'));

      expect((await repo.getById('a')).recipe, 'Changed');
      expect(await repo.getAll(), hasLength(2));
    });

    test('update keeps done, and the next getAll returns it', () async {
      final repo = build();

      await repo.update(plan('a', 'Soup').copyWith(done: true));

      final all = await repo.getAll();
      expect(all.firstWhere((p) => p.id == 'a').done, isTrue);
      expect(all.firstWhere((p) => p.id == 'b').done, isFalse);
    });

    test('update of an unknown id throws NotFoundException', () async {
      final repo = build();

      await expectLater(
        repo.update(plan('zzz', 'X')),
        throwsA(isA<NotFoundException>()),
      );
    });

    test('update without an id is a programming error', () async {
      final repo = build();

      await expectLater(repo.update(draft('X')), throwsA(isA<ArgumentError>()));
    });

    test('delete removes the plan', () async {
      final repo = build();

      await repo.delete('a');

      expect((await repo.getAll()).map((p) => p.id), ['b']);
    });

    test('delete of an unknown id throws NotFoundException', () async {
      final repo = build();

      await expectLater(repo.delete('zzz'), throwsA(isA<NotFoundException>()));
    });
  });

  group('failing on demand', () {
    test('failWith makes every call fail', () async {
      final repo = build(failWith: const ServerException(503));

      await expectLater(repo.getAll(), throwsA(isA<ServerException>()));
      await expectLater(repo.delete('a'), throwsA(isA<ServerException>()));
    });

    test('failOnce fails the first call only', () async {
      final repo = build(
        failWith: const NoConnectionException(),
        failOnce: true,
      );

      await expectLater(repo.getAll(), throwsA(isA<NoConnectionException>()));
      expect(await repo.getAll(), hasLength(2));
    });

    test('a failed delete changes nothing', () async {
      final repo = build(
        failWith: const NoConnectionException(),
        failOnce: true,
      );

      await expectLater(
        repo.delete('a'),
        throwsA(isA<NoConnectionException>()),
      );

      expect(await repo.getAll(), hasLength(2));
    });

    test('failOnDemand starts and stopFailing ends the failures', () async {
      final repo = build();

      expect(await repo.getAll(), isNotEmpty);
      repo.failOnDemand();
      await expectLater(repo.getAll(), throwsA(isA<NoConnectionException>()));
      repo.stopFailing();
      expect(await repo.getAll(), isNotEmpty);
    });

    test('callCount counts failed calls too', () async {
      final repo = build(
        failWith: const NoConnectionException(),
        failOnce: true,
      );

      await expectLater(repo.getAll(), throwsA(isA<NoConnectionException>()));
      await repo.getAll();

      expect(repo.callCount, 2);
    });
  });
}
