import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/features/collection/collection_notifier.dart';
import 'package:meal_planner/features/collection/collection_state.dart';
import 'package:meal_planner/features/collection/fake_meal_plan_repository.dart';
import 'package:meal_planner/features/collection/meal_plan.dart';

import 'gated_meal_plan_repository.dart';

MealPlan plan(String? id, String recipe) => MealPlan(
  id: id,
  recipeId: '1',
  recipe: recipe,
  day: DateTime(2026, 12, 5),
  servings: 2,
  done: false,
);

List<CollectionState> record(CollectionNotifier notifier) {
  final seen = <CollectionState>[];
  notifier.addListener(() => seen.add(notifier.state));
  return seen;
}

List<String?> ids(CollectionNotifier notifier) =>
    (notifier.state as CollectionData).items.map((p) => p.id).toList();

void main() {
  CollectionNotifier build(FakeMealPlanRepository repo) {
    final notifier = CollectionNotifier(repo);
    addTearDown(notifier.dispose);
    return notifier;
  }

  test('starts in Loading', () {
    expect(build(FakeMealPlanRepository()).state, isA<CollectionLoading>());
  });

  group('load', () {
    test('Loading then Data when there are plans', () async {
      final notifier = build(
        FakeMealPlanRepository(plans: [plan('a', 'Soup')]),
      );
      final seen = record(notifier);

      await notifier.load();

      expect(seen, [isA<CollectionLoading>(), isA<CollectionData>()]);
      expect(ids(notifier), ['a']);
    });

    test('Loading then Empty when there are none', () async {
      final notifier = build(FakeMealPlanRepository());
      final seen = record(notifier);

      await notifier.load();

      expect(seen, [isA<CollectionLoading>(), isA<CollectionEmpty>()]);
    });

    test('Loading then Error on NoConnectionException', () async {
      final notifier = build(
        FakeMealPlanRepository(failWith: const NoConnectionException()),
      );
      final seen = record(notifier);

      await notifier.load();

      expect(seen, [isA<CollectionLoading>(), isA<CollectionError>()]);
      expect(
        (notifier.state as CollectionError).error,
        isA<NoConnectionException>(),
      );
    });

    test('an older response cannot overwrite a newer load', () async {
      final gate = GatedMealPlanRepository();
      final notifier = CollectionNotifier(gate);
      addTearDown(notifier.dispose);

      final first = notifier.load();
      final second = notifier.load();
      gate.completeLoadAt(1, [plan('new', 'Newer')]);
      await second;
      gate.completeLoadAt(0, [plan('old', 'Older')]);
      await first;

      expect(ids(notifier), ['new']);
    });
  });

  group('dispose during a request (R12)', () {
    test('a late result does not notify or throw', () async {
      final gate = GatedMealPlanRepository();
      final notifier = CollectionNotifier(gate);
      var notifications = 0;
      notifier.addListener(() => notifications++);

      final pending = notifier.load();
      expect(notifications, 1); // Loading
      notifier.dispose();
      gate.completeLoadAt(0, [plan('a', 'Soup')]);
      await pending; // without the _disposed flag this throws in debug

      expect(notifications, 1);
    });

    test('a late error does not notify or throw', () async {
      final gate = GatedMealPlanRepository();
      final notifier = CollectionNotifier(gate);
      var notifications = 0;
      notifier.addListener(() => notifications++);

      final pending = notifier.load();
      notifier.dispose();
      gate.failLoadAt(0, const NoConnectionException());
      await pending;

      expect(notifications, 1);
    });
  });

  group('changes reload the list from the server', () {
    test('create adds the plan with a server id', () async {
      final repo = FakeMealPlanRepository(plans: [plan('a', 'Soup')]);
      final notifier = build(repo);
      final seen = record(notifier);

      await notifier.create(plan(null, 'Pasta'));

      expect(ids(notifier), ['a', 'fake-1']);
      expect(seen, [isA<CollectionLoading>(), isA<CollectionData>()]);
    });

    test('update shows the changed plan', () async {
      final notifier = build(
        FakeMealPlanRepository(plans: [plan('a', 'Soup')]),
      );

      await notifier.update(plan('a', 'Changed'));

      final items = (notifier.state as CollectionData).items;
      expect(items.single.recipe, 'Changed');
    });

    test('delete removes the plan, and the last one gives Empty', () async {
      final notifier = build(
        FakeMealPlanRepository(plans: [plan('a', 'Soup'), plan('b', 'Pasta')]),
      );

      await notifier.delete('a');
      expect(ids(notifier), ['b']);

      await notifier.delete('b');
      expect(notifier.state, isA<CollectionEmpty>());
    });

    test(
      'a failed delete shows the error, and a reload still has the plan',
      () async {
        final repo = FakeMealPlanRepository(
          plans: [plan('a', 'Soup')],
          failWith: const ServerException(503),
          failOnce: true,
        );
        final notifier = build(repo);

        await notifier.delete('a');
        expect(notifier.state, isA<CollectionError>());

        await notifier.load();
        expect(ids(notifier), ['a']);
      },
    );
  });

  group('count (what the badge selects)', () {
    test('is 0 while loading, then the number of plans', () async {
      final notifier = build(
        FakeMealPlanRepository(plans: [plan('a', 'Soup'), plan('b', 'Pasta')]),
      );
      expect(notifier.count, 0);

      await notifier.load();

      expect(notifier.count, 2);
    });

    test('follows a delete, and is 0 when the list is empty', () async {
      final notifier = build(
        FakeMealPlanRepository(plans: [plan('a', 'Soup')]),
      );
      await notifier.load();
      expect(notifier.count, 1);

      await notifier.delete('a');

      expect(notifier.state, isA<CollectionEmpty>());
      expect(notifier.count, 0);
    });

    test('is 0 after an error', () async {
      final notifier = build(
        FakeMealPlanRepository(failWith: const NoConnectionException()),
      );

      await notifier.load();

      expect(notifier.count, 0);
    });
  });
}
