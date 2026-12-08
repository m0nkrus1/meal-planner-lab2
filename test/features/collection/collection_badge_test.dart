import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/collection/collection_badge.dart';
import 'package:meal_planner/features/collection/collection_notifier.dart';
import 'package:meal_planner/features/collection/fake_meal_plan_repository.dart';
import 'package:meal_planner/features/collection/meal_plan.dart';
import 'package:provider/provider.dart';

/// A notifier that can notify without changing anything the badge shows.
class NoisyCollectionNotifier extends CollectionNotifier {
  NoisyCollectionNotifier(super.repository);

  void poke() => notifyListeners();
}

MealPlan plan(String id) => MealPlan(
  id: id,
  recipeId: '1',
  recipe: 'Soup $id',
  day: DateTime(2099, 1, 1),
  servings: 2,
  done: false,
);

void main() {
  testWidgets('select: no rebuild when the notifier notifies the same count', (
    tester,
  ) async {
    final notifier = NoisyCollectionNotifier(
      FakeMealPlanRepository(plans: [plan('a'), plan('b')]),
    );
    addTearDown(notifier.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChangeNotifierProvider<CollectionNotifier>.value(
            value: notifier,
            child: const CollectionBadge(child: Icon(Icons.bookmark)),
          ),
        ),
      ),
    );
    await notifier.load();
    await tester.pump();
    expect(find.text('2'), findsOneWidget);

    var badgeBuilds = 0;
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      if (element.widget is CollectionBadge) badgeBuilds++;
    };
    addTearDown(() => debugOnRebuildDirtyWidget = null);

    notifier.poke();
    await tester.pump();
    expect(badgeBuilds, 0, reason: 'same count: the badge must not rebuild');

    await notifier.delete('a');
    await tester.pump();
    expect(badgeBuilds, greaterThan(0), reason: 'the count changed');
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('the label is hidden at 0 and shown from 1', (tester) async {
    final notifier = NoisyCollectionNotifier(FakeMealPlanRepository());
    addTearDown(notifier.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ChangeNotifierProvider<CollectionNotifier>.value(
            value: notifier,
            child: const CollectionBadge(child: Icon(Icons.bookmark)),
          ),
        ),
      ),
    );

    expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, isFalse);

    await notifier.create(plan('x'));
    await tester.pump();

    expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, isTrue);
    expect(find.text('1'), findsOneWidget);
  });
}
