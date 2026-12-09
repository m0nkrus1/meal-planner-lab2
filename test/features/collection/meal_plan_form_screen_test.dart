import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/features/collection/fake_meal_plan_repository.dart';
import 'package:meal_planner/features/collection/meal_plan.dart';
import 'package:meal_planner/features/collection/meal_plan_form_screen.dart';
import 'package:meal_planner/features/collection/meal_plan_repository.dart';

import 'gated_meal_plan_repository.dart';

final existing = MealPlan(
  id: '1',
  recipeId: '52772',
  recipe: 'Soup',
  day: DateTime(2026, 12, 5),
  servings: 3,
  done: false,
);

/// What the form popped with, one entry per closed form (null = left).
final results = <MealPlan?>[];

/// Opens the form from a host screen, so it has a route to pop back to.
/// The window is tall, so every field and the Save button are on screen.
Future<void> openForm(
  WidgetTester tester,
  MealPlanRepository repo, {
  MealPlan? initial,
}) async {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                final saved = await Navigator.of(context).push<MealPlan>(
                  MaterialPageRoute<MealPlan>(
                    builder: (context) => MealPlanFormScreen(
                      repository: repo,
                      initialPlan: initial,
                    ),
                  ),
                );
                results.add(saved);
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Finder recipeField() => find.byType(TextFormField).first;

void main() {
  setUp(results.clear);

  group('validation (R24)', () {
    testWidgets('Save with an empty recipe shows the error and sends nothing', (
      tester,
    ) async {
      final repo = FakeMealPlanRepository();
      await openForm(tester, repo);

      await tester.tap(find.text('Сохранить'));
      await tester.pump();

      expect(find.text('Введите название блюда'), findsOneWidget);
      expect(repo.callCount, 0);
      expect(find.byType(MealPlanFormScreen), findsOneWidget);
    });

    testWidgets(
      'the error appears while typing, before Save (onUserInteraction)',
      (tester) async {
        await openForm(tester, FakeMealPlanRepository());

        await tester.enterText(recipeField(), '   ');
        await tester.pump();

        expect(find.text('Введите название блюда'), findsOneWidget);
      },
    );
  });

  group('fields', () {
    testWidgets('the day field opens a date picker and shows the picked date', (
      tester,
    ) async {
      await openForm(
        tester,
        FakeMealPlanRepository(plans: [existing]),
        initial: existing,
      );
      expect(find.text('05/12/2026'), findsOneWidget);

      await tester.tap(find.text('05/12/2026'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('20'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.text('20/12/2026'), findsAtLeastNWidgets(1));
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();
      expect(results.single?.day, DateTime(2026, 12, 20));
    });

    testWidgets('servings default to 2 and are saved as 2', (tester) async {
      await openForm(tester, FakeMealPlanRepository());

      await tester.enterText(recipeField(), 'Curry');
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();

      expect(results.single?.servings, 2);
    });

    testWidgets('the dropdown changes the servings that are saved', (
      tester,
    ) async {
      await openForm(tester, FakeMealPlanRepository());

      await tester.enterText(recipeField(), 'Curry');
      await tester.tap(find.byType(DropdownButtonFormField<int>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('5').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();

      expect(results.single?.servings, 5);
    });

    testWidgets('edit mode shows the plan and saves with the same id', (
      tester,
    ) async {
      final repo = FakeMealPlanRepository(plans: [existing]);
      await openForm(tester, repo, initial: existing);
      expect(find.text('Редактировать план'), findsOneWidget);
      expect(
        tester.widget<TextFormField>(recipeField()).controller?.text,
        'Soup',
      );

      await tester.enterText(recipeField(), 'Pasta');
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();

      expect(results.single?.id, '1');
      expect((await repo.getById('1')).recipe, 'Pasta');
    });

    testWidgets('blank notes and no rating are saved as null', (tester) async {
      await openForm(tester, FakeMealPlanRepository());

      await tester.enterText(recipeField(), 'Curry');
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();

      expect(results.single?.notes, isNull);
      expect(results.single?.rating, isNull);
    });
  });

  group('create', () {
    testWidgets('returns the saved plan with a server id through pop', (
      tester,
    ) async {
      final repo = FakeMealPlanRepository();
      await openForm(tester, repo);

      await tester.enterText(recipeField(), 'Curry');
      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();

      expect(find.byType(MealPlanFormScreen), findsNothing);
      final saved = results.single;
      expect(saved?.id, 'fake-1');
      expect(saved?.recipe, 'Curry');
      expect((await repo.getAll()).single.id, 'fake-1');
    });
  });

  group('PopScope (R25)', () {
    testWidgets('a clean form closes without asking', (tester) async {
      await openForm(tester, FakeMealPlanRepository());

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('Выйти без сохранения?'), findsNothing);
      expect(find.byType(MealPlanFormScreen), findsNothing);
      expect(results, [null]);
    });

    testWidgets('a dirty form asks; Stay keeps it, Leave closes it', (
      tester,
    ) async {
      await openForm(tester, FakeMealPlanRepository());
      await tester.enterText(recipeField(), 'Curry');
      await tester.pump();

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Выйти без сохранения?'), findsOneWidget);

      await tester.tap(find.text('Остаться'));
      await tester.pumpAndSettle();
      expect(find.text('Выйти без сохранения?'), findsNothing);
      expect(find.byType(MealPlanFormScreen), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Выйти'));
      await tester.pumpAndSettle();
      expect(find.byType(MealPlanFormScreen), findsNothing);
      expect(results, [null]);
    });

    testWidgets('an edit form is clean until something changes', (
      tester,
    ) async {
      await openForm(
        tester,
        FakeMealPlanRepository(plans: [existing]),
        initial: existing,
      );

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('Выйти без сохранения?'), findsNothing);
      expect(find.byType(MealPlanFormScreen), findsNothing);
    });

    testWidgets('Save on a dirty form never asks', (tester) async {
      await openForm(tester, FakeMealPlanRepository());
      await tester.enterText(recipeField(), 'Curry');
      await tester.pump();

      await tester.tap(find.text('Сохранить'));
      await tester.pumpAndSettle();

      expect(find.text('Выйти без сохранения?'), findsNothing);
      expect(find.byType(MealPlanFormScreen), findsNothing);
      expect(results.single?.recipe, 'Curry');
    });
  });

  group('Save in flight (R26)', () {
    testWidgets(
      'the button is disabled with a spinner, a double tap sends one',
      (tester) async {
        final gate = GatedMealPlanRepository();
        await openForm(tester, gate);
        await tester.enterText(recipeField(), 'Curry');

        await tester.tap(find.text('Сохранить'));
        await tester.tap(find.text('Сохранить')); // no frame in between
        await tester.pump();

        expect(gate.createCount, 1);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNull,
        );

        gate.completeCreateAt(0, existing.copyWith(recipe: 'Curry'));
        await tester.pumpAndSettle();

        expect(find.byType(MealPlanFormScreen), findsNothing);
        expect(results.single?.recipe, 'Curry');
      },
    );

    testWidgets('a failed save keeps the form, shows why and re-enables Save', (
      tester,
    ) async {
      final repo = FakeMealPlanRepository(
        failWith: const ServerException(503),
        failOnce: true,
      );
      await openForm(tester, repo);
      await tester.enterText(recipeField(), 'Curry');

      await tester.tap(find.text('Сохранить'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));

      expect(find.byType(MealPlanFormScreen), findsOneWidget);
      expect(find.textContaining('503'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNotNull,
      );

      await tester.tap(find.text('Сохранить')); // the retry succeeds
      await tester.pumpAndSettle();
      expect(results.single?.id, 'fake-1');
      expect(repo.callCount, 2);
    });

    testWidgets(
      'a non-API error (update of a plan without an id) shows a SnackBar, '
      're-enables Save and keeps the form',
      (tester) async {
        final noId = MealPlan(
          id: null, // e.g. a server response without "id"
          recipeId: existing.recipeId,
          recipe: existing.recipe,
          day: existing.day,
          servings: existing.servings,
          done: existing.done,
        );
        final repo = FakeMealPlanRepository(plans: [existing]);
        await openForm(tester, repo, initial: noId);

        await tester.enterText(recipeField(), 'Pasta');
        await tester.tap(find.text('Сохранить'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 750));

        expect(
          find.textContaining('Не удалось сохранить план'),
          findsOneWidget,
        );
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(
          tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
          isNotNull,
        );
        expect(find.byType(MealPlanFormScreen), findsOneWidget);
        expect(results, isEmpty);
      },
    );
  });
}
