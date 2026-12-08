import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/core/ui/state_views.dart';
import 'package:meal_planner/features/collection/collection_list_screen.dart';
import 'package:meal_planner/features/collection/collection_notifier.dart';
import 'package:meal_planner/features/collection/fake_meal_plan_repository.dart';
import 'package:meal_planner/features/collection/meal_plan.dart';
import 'package:meal_planner/features/collection/meal_plan_card.dart';
import 'package:meal_planner/features/collection/meal_plan_form_screen.dart';
import 'package:meal_planner/features/collection/meal_plan_repository.dart';
import 'package:provider/provider.dart';

import 'gated_meal_plan_repository.dart';

MealPlan plan(String id, String recipe) => MealPlan(
  id: id,
  recipeId: '1',
  recipe: recipe,
  day: DateTime(2099, 1, 1),
  servings: 2,
  done: false,
);

/// A tall window, so the form's Save button is on screen after a push.
Future<void> pumpScreen(WidgetTester tester, MealPlanRepository repo) async {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: MultiProvider(
        providers: [
          Provider<MealPlanRepository>.value(value: repo),
          ChangeNotifierProvider(create: (_) => CollectionNotifier(repo)),
        ],
        child: const CollectionListScreen(),
      ),
    ),
  );
}

void main() {
  group('four states (R21)', () {
    testWidgets('loading while the first request is in flight', (tester) async {
      await pumpScreen(tester, GatedMealPlanRepository());

      expect(find.byType(LoadingView), findsOneWidget);
    });

    testWidgets('data: one MealPlanCard per plan', (tester) async {
      final repo = FakeMealPlanRepository(
        plans: [plan('a', 'Soup'), plan('b', 'Pasta')],
      );
      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();

      expect(find.byType(MealPlanCard), findsNWidgets(2));
      expect(find.text('Soup'), findsOneWidget);
    });

    testWidgets('empty: a sentence and an Add action', (tester) async {
      await pumpScreen(tester, FakeMealPlanRepository());
      await tester.pumpAndSettle();

      expect(find.byType(EmptyView), findsOneWidget);
      expect(find.text('Планов пока нет'), findsOneWidget);
      expect(find.text('Добавить'), findsOneWidget);
    });

    testWidgets('error: Retry loads again and shows the data', (tester) async {
      final repo = FakeMealPlanRepository(
        plans: [plan('a', 'Soup')],
        failWith: const NoConnectionException(),
        failOnce: true,
      );
      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();
      expect(find.byType(ErrorView), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.byType(ErrorView), findsNothing);
      expect(find.byType(MealPlanCard), findsOneWidget);
      expect(repo.callCount, 2);
    });
  });

  group('delete (R23)', () {
    Future<FakeMealPlanRepository> openWithTwoPlans(WidgetTester tester) async {
      final repo = FakeMealPlanRepository(
        plans: [plan('a', 'Soup'), plan('b', 'Pasta')],
      );
      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();
      return repo;
    }

    testWidgets('the delete button asks first', (tester) async {
      await openWithTwoPlans(tester);

      await tester.tap(find.byTooltip('Удалить').first);
      await tester.pumpAndSettle();

      expect(find.text('Удалить?'), findsOneWidget);
    });

    testWidgets('Cancel deletes nothing', (tester) async {
      final repo = await openWithTwoPlans(tester);

      await tester.tap(find.byTooltip('Удалить').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Отмена'));
      await tester.pumpAndSettle();

      expect(find.text('Удалить?'), findsNothing);
      expect(find.byType(MealPlanCard), findsNWidgets(2));
      expect((await repo.getAll()), hasLength(2));
    });

    testWidgets('Delete removes the plan on the server and in the list', (
      tester,
    ) async {
      final repo = await openWithTwoPlans(tester);

      await tester.tap(find.byTooltip('Удалить').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Удалить'));
      await tester.pumpAndSettle();

      expect(find.byType(MealPlanCard), findsOneWidget);
      expect(find.text('Soup'), findsNothing);
      expect((await repo.getAll()).map((p) => p.id), ['b']);
    });
  });

  group('form', () {
    testWidgets('the floating button opens the empty form', (tester) async {
      await pumpScreen(tester, FakeMealPlanRepository());
      await tester.pumpAndSettle();

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      expect(find.byType(MealPlanFormScreen), findsOneWidget);
      expect(find.text('Новый план'), findsOneWidget);
    });

    testWidgets('the Add button of the empty state opens the form', (
      tester,
    ) async {
      await pumpScreen(tester, FakeMealPlanRepository());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Добавить'));
      await tester.pumpAndSettle();

      expect(find.byType(MealPlanFormScreen), findsOneWidget);
    });

    testWidgets('a saved new plan appears in the list', (tester) async {
      await pumpScreen(tester, FakeMealPlanRepository());
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextFormField).first, 'Curry');
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();

      expect(find.byType(MealPlanFormScreen), findsNothing);
      expect(find.byType(MealPlanCard), findsOneWidget);
      expect(find.text('Curry'), findsOneWidget);
    });

    testWidgets('tapping a card edits it, and the list shows the change', (
      tester,
    ) async {
      final repo = FakeMealPlanRepository(plans: [plan('a', 'Soup')]);
      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Soup'));
      await tester.pumpAndSettle();
      expect(find.text('Редактировать план'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, 'Pasta');
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();

      expect(find.byType(MealPlanFormScreen), findsNothing);
      expect(find.text('Pasta'), findsOneWidget);
      expect(find.text('Soup'), findsNothing);
    });

    testWidgets('leaving the form without saving does not reload the list', (
      tester,
    ) async {
      final repo = FakeMealPlanRepository(plans: [plan('a', 'Soup')]);
      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();
      expect(repo.callCount, 1);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.pageBack(); // a clean form closes without asking
      await tester.pumpAndSettle();

      expect(find.byType(MealPlanFormScreen), findsNothing);
      expect(repo.callCount, 1, reason: 'a null result must not reload');
    });
  });
}
