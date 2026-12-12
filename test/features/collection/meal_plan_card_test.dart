import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/collection/meal_plan.dart';
import 'package:meal_planner/features/collection/meal_plan_card.dart';

MealPlan plan({DateTime? day, bool done = false, double? rating}) => MealPlan(
  id: '1',
  recipeId: '1',
  recipe: 'Soup',
  day: day ?? DateTime(2099, 1, 1),
  servings: 3,
  done: done,
  rating: rating,
);

Future<void> pumpCard(
  WidgetTester tester,
  MealPlan plan, {
  VoidCallback? onTap,
  VoidCallback? onDelete,
  ValueChanged<bool>? onToggleDone,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: MealPlanCard(
          plan,
          onTap: onTap ?? () {},
          onDelete: onDelete ?? () {},
          onToggleDone: onToggleDone,
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('shows the recipe, the day, servings and rating', (tester) async {
    await pumpCard(tester, plan(rating: 4.5));

    expect(find.text('Soup'), findsOneWidget);
    expect(find.text('01/01/2099 · 3 порц. · ★ 4.5'), findsOneWidget);
  });

  testWidgets('a future day that is not done is planned', (tester) async {
    await pumpCard(tester, plan());

    expect(find.text('Запланировано'), findsOneWidget);
  });

  testWidgets('a past day that is not done is overdue', (tester) async {
    await pumpCard(tester, plan(day: DateTime(2000, 1, 1)));

    expect(find.text('Просрочено'), findsOneWidget);
  });

  testWidgets('a done plan is done, even in the past', (tester) async {
    await pumpCard(tester, plan(day: DateTime(2000, 1, 1), done: true));

    expect(find.text('Готово'), findsOneWidget);
    expect(find.text('Просрочено'), findsNothing);
  });

  testWidgets('tapping the card and the delete button call their callbacks', (
    tester,
  ) async {
    var taps = 0;
    var deletes = 0;
    await pumpCard(
      tester,
      plan(),
      onTap: () => taps++,
      onDelete: () => deletes++,
    );

    await tester.tap(find.text('Soup'));
    await tester.tap(find.byTooltip('Удалить'));

    expect(taps, 1);
    expect(deletes, 1);
  });

  group('done checkbox', () {
    Checkbox checkbox(WidgetTester tester) =>
        tester.widget<Checkbox>(find.byType(Checkbox));

    testWidgets('shows plan.done', (tester) async {
      await pumpCard(tester, plan(), onToggleDone: (_) {});
      expect(checkbox(tester).value, isFalse);

      await pumpCard(tester, plan(done: true), onToggleDone: (_) {});
      expect(checkbox(tester).value, isTrue);
    });

    testWidgets('has the «Отметить приготовленным» tooltip', (tester) async {
      await pumpCard(tester, plan(), onToggleDone: (_) {});

      expect(find.byTooltip(MealPlanCard.toggleDoneLabel), findsOneWidget);
    });

    testWidgets('a tap on an open plan calls onToggleDone(true)', (
      tester,
    ) async {
      final calls = <bool>[];
      await pumpCard(tester, plan(), onToggleDone: calls.add);

      await tester.tap(find.byType(Checkbox));

      expect(calls, [true]);
    });

    testWidgets('a tap on a done plan calls onToggleDone(false)', (
      tester,
    ) async {
      final calls = <bool>[];
      await pumpCard(tester, plan(done: true), onToggleDone: calls.add);

      await tester.tap(find.byType(Checkbox));

      expect(calls, [false]);
    });

    testWidgets('no onToggleDone: the checkbox is disabled', (tester) async {
      await pumpCard(tester, plan());

      expect(checkbox(tester).onChanged, isNull);
      await tester.tap(find.byType(Checkbox));
      expect(checkbox(tester).value, isFalse);
    });

    testWidgets('a done plan has a struck-through title', (tester) async {
      await pumpCard(tester, plan(done: true), onToggleDone: (_) {});

      final title = tester.widget<Text>(find.text('Soup'));
      expect(title.style?.decoration, TextDecoration.lineThrough);
      expect(find.text('Готово'), findsOneWidget, reason: 'the chip stays');
    });

    testWidgets('an open plan has a plain title', (tester) async {
      await pumpCard(tester, plan(), onToggleDone: (_) {});

      final title = tester.widget<Text>(find.text('Soup'));
      expect(title.style?.decoration, isNot(TextDecoration.lineThrough));
    });
  });
}
