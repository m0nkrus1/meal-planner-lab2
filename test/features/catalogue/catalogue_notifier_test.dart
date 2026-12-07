import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/features/catalogue/catalogue_notifier.dart';
import 'package:meal_planner/features/catalogue/catalogue_state.dart';
import 'package:meal_planner/features/catalogue/fake_catalogue_repository.dart';
import 'package:meal_planner/features/catalogue/meal.dart';

import 'gated_catalogue_repository.dart';

const soup = Meal(id: '1', name: 'Tomato Soup');
const pasta = Meal(id: '2', name: 'Arrabiata Pasta');

/// Records every state the notifier publishes.
List<CatalogueState> record(CatalogueNotifier notifier) {
  final seen = <CatalogueState>[];
  notifier.addListener(() => seen.add(notifier.state));
  return seen;
}

void main() {
  test('starts in Loading', () {
    final notifier = CatalogueNotifier(FakeCatalogueRepository());
    addTearDown(notifier.dispose);

    expect(notifier.state, isA<CatalogueLoading>());
  });

  group('search', () {
    test('Loading then Data when there are results', () async {
      final notifier = CatalogueNotifier(
        FakeCatalogueRepository(meals: [soup, pasta]),
      );
      addTearDown(notifier.dispose);
      final seen = record(notifier);

      await notifier.search('soup');

      expect(seen, [isA<CatalogueLoading>(), isA<CatalogueData>()]);
      final data = notifier.state as CatalogueData;
      expect(data.items, [soup]);
      expect(data.isStale, isFalse);
    });

    test('Loading then Empty when nothing matches', () async {
      final notifier = CatalogueNotifier(
        FakeCatalogueRepository(meals: [soup]),
      );
      addTearDown(notifier.dispose);
      final seen = record(notifier);

      await notifier.search('zzz');

      expect(seen, [isA<CatalogueLoading>(), isA<CatalogueEmpty>()]);
    });

    test('Loading then Error on NoConnectionException', () async {
      final notifier = CatalogueNotifier(
        FakeCatalogueRepository(failWith: const NoConnectionException()),
      );
      addTearDown(notifier.dispose);
      final seen = record(notifier);

      await notifier.search('soup');

      expect(seen, [isA<CatalogueLoading>(), isA<CatalogueError>()]);
      final error = notifier.state as CatalogueError;
      expect(error.error, isA<NoConnectionException>());
    });

    test('a search after an error can succeed (Retry)', () async {
      final repo = FakeCatalogueRepository(
        meals: [soup],
        failWith: const NoConnectionException(),
        failOnce: true,
      );
      final notifier = CatalogueNotifier(repo);
      addTearDown(notifier.dispose);

      await notifier.search('soup');
      expect(notifier.state, isA<CatalogueError>());

      await notifier.search('soup');
      expect(notifier.state, isA<CatalogueData>());
    });

    test('an older response cannot overwrite a newer search', () async {
      final gate = GatedCatalogueRepository();
      final notifier = CatalogueNotifier(gate);
      addTearDown(notifier.dispose);

      final first = notifier.search('soup');
      final second = notifier.search('pasta');
      gate.completeAt(1, [pasta]); // the newer search answers first
      await second;
      gate.completeAt(0, [soup]); // the older one answers late
      await first;

      final data = notifier.state as CatalogueData;
      expect(data.items, [pasta]);
    });
  });

  group('dispose during a request (R12)', () {
    test('a late result does not notify or throw', () async {
      final gate = GatedCatalogueRepository();
      final notifier = CatalogueNotifier(gate);
      var notifications = 0;
      notifier.addListener(() => notifications++);

      final pending = notifier.search('soup');
      expect(notifications, 1); // Loading
      notifier.dispose();
      gate.completeAt(0, [soup]);
      await pending; // without the _disposed flag this throws in debug

      expect(notifications, 1);
    });

    test('a late error does not notify or throw', () async {
      final gate = GatedCatalogueRepository();
      final notifier = CatalogueNotifier(gate);
      var notifications = 0;
      notifier.addListener(() => notifications++);

      final pending = notifier.search('soup');
      notifier.dispose();
      gate.failAt(0, const NoConnectionException());
      await pending;

      expect(notifications, 1);
    });
  });
}
