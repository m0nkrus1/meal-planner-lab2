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
import 'package:meal_planner/features/settings/settings_notifier.dart';
import 'package:provider/provider.dart';

import '../settings/fake_settings.dart';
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
/// [settings] is what SharedPreferences holds, e.g. `{'default_filter': 'done'}`.
Future<void> pumpScreen(
  WidgetTester tester,
  MealPlanRepository repo, {
  Map<String, Object> settings = const {},
}) async {
  final settingsNotifier = await fakeSettings(settings);
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: MultiProvider(
        providers: [
          ChangeNotifierProvider<SettingsNotifier>.value(
            value: settingsNotifier,
          ),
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

  group('default filter from Settings', () {
    MealPlan withStatus(
      String id,
      String recipe, {
      bool done = false,
      int? year,
    }) => plan(
      id,
      recipe,
    ).copyWith(done: done, day: DateTime(year ?? 2099, 1, 1));

    final plans = [
      withStatus('a', 'Planned soup'),
      withStatus('b', 'Done pasta', done: true),
      withStatus('c', 'Overdue curry', year: 2000),
    ];

    testWidgets("filter='done' shows only the done plans", (tester) async {
      await pumpScreen(
        tester,
        FakeMealPlanRepository(plans: plans),
        settings: {'default_filter': 'done'},
      );
      await tester.pumpAndSettle();

      expect(find.byType(MealPlanCard), findsOneWidget);
      expect(find.text('Done pasta'), findsOneWidget);
      expect(find.text('Planned soup'), findsNothing);
      expect(find.text('Overdue curry'), findsNothing);
    });

    testWidgets("filter='overdue' shows only the overdue plans", (
      tester,
    ) async {
      await pumpScreen(
        tester,
        FakeMealPlanRepository(plans: plans),
        settings: {'default_filter': 'overdue'},
      );
      await tester.pumpAndSettle();

      expect(find.byType(MealPlanCard), findsOneWidget);
      expect(find.text('Overdue curry'), findsOneWidget);
    });

    testWidgets('no filter shows every plan', (tester) async {
      await pumpScreen(tester, FakeMealPlanRepository(plans: plans));
      await tester.pumpAndSettle();

      expect(find.byType(MealPlanCard), findsNWidgets(3));
    });

    testWidgets('nothing matches: a message, not a blank list', (tester) async {
      await pumpScreen(
        tester,
        FakeMealPlanRepository(plans: [withStatus('a', 'Planned soup')]),
        settings: {'default_filter': 'done'},
      );
      await tester.pumpAndSettle();

      expect(find.byType(MealPlanCard), findsNothing);
      expect(
        find.textContaining('Нет планов для выбранного фильтра'),
        findsOneWidget,
      );
    });

    testWidgets('a filter change in Settings updates the list at once', (
      tester,
    ) async {
      await pumpScreen(tester, FakeMealPlanRepository(plans: plans));
      await tester.pumpAndSettle();
      expect(find.byType(MealPlanCard), findsNWidgets(3));

      final context = tester.element(find.byType(CollectionListScreen));
      context.read<SettingsNotifier>().setDefaultFilter('planned');
      await tester.pump();

      expect(find.byType(MealPlanCard), findsOneWidget);
      expect(find.text('Planned soup'), findsOneWidget);
    });
  });

  group('weekday chips', () {
    MealPlan on(String id, String recipe, int weekday) =>
        plan(id, recipe).copyWith(dayOfWeek: () => weekday);

    final week = [
      on('a', 'Monday soup', DateTime.monday),
      on('b', 'Friday pasta', DateTime.friday),
      on('c', 'Another monday', DateTime.monday),
    ];

    testWidgets('«Все» is selected first and shows every plan', (tester) async {
      await pumpScreen(tester, FakeMealPlanRepository(plans: week));
      await tester.pumpAndSettle();

      final all = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'Все'),
      );
      expect(all.selected, isTrue);
      expect(find.byType(ChoiceChip), findsNWidgets(8));
      expect(find.byType(MealPlanCard), findsNWidgets(3));
    });

    testWidgets('a day shows only its plans; «Все» brings all back', (
      tester,
    ) async {
      await pumpScreen(tester, FakeMealPlanRepository(plans: week));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Пн'));
      await tester.pump();
      expect(find.byType(MealPlanCard), findsNWidgets(2));
      expect(find.text('Friday pasta'), findsNothing);

      await tester.tap(find.text('Пт'));
      await tester.pump();
      expect(find.byType(MealPlanCard), findsOneWidget);
      expect(find.text('Friday pasta'), findsOneWidget);

      await tester.tap(find.text('Все'));
      await tester.pump();
      expect(find.byType(MealPlanCard), findsNWidgets(3));
    });

    testWidgets('a plan without dayOfWeek is filed under its date', (
      tester,
    ) async {
      // 2099-01-01 is a Thursday.
      await pumpScreen(
        tester,
        FakeMealPlanRepository(plans: [plan('a', 'Dated soup')]),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Чт'));
      await tester.pump();

      expect(find.text('Dated soup'), findsOneWidget);
    });

    testWidgets('an empty day: a message with a way back, chips stay', (
      tester,
    ) async {
      await pumpScreen(tester, FakeMealPlanRepository(plans: week));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Ср'));
      await tester.pump();

      expect(find.byType(MealPlanCard), findsNothing);
      expect(find.text('Нет планов на этот день (Ср)'), findsOneWidget);
      expect(find.byType(ChoiceChip), findsNWidgets(8));

      await tester.tap(find.text('Показать все'));
      await tester.pump();
      expect(find.byType(MealPlanCard), findsNWidgets(3));
    });

    testWidgets('works on top of the Settings status filter', (tester) async {
      await pumpScreen(
        tester,
        FakeMealPlanRepository(
          plans: [
            ...week,
            on('d', 'Done monday', DateTime.monday).copyWith(done: true),
          ],
        ),
        settings: {'default_filter': 'done'},
      );
      await tester.pumpAndSettle();
      expect(find.byType(MealPlanCard), findsOneWidget);

      await tester.tap(find.text('Пт'));
      await tester.pump();
      expect(find.byType(MealPlanCard), findsNothing);

      await tester.tap(find.text('Пн'));
      await tester.pump();
      expect(find.text('Done monday'), findsOneWidget);
    });
  });

  group('mark as cooked (R23, R26)', () {
    Checkbox checkbox(WidgetTester tester) =>
        tester.widget<Checkbox>(find.byType(Checkbox));

    /// The screen with [plans] loaded through the gate (load #0 done).
    Future<GatedMealPlanRepository> openWith(
      WidgetTester tester,
      List<MealPlan> plans,
    ) async {
      final repo = GatedMealPlanRepository();
      await pumpScreen(tester, repo);
      await tester.pump(); // the post-frame load starts
      repo.completeLoadAt(0, plans);
      await tester.pump();
      return repo;
    }

    testWidgets('a tap updates done on the server, reloads, shows «Готово»', (
      tester,
    ) async {
      final repo = await openWith(tester, [plan('a', 'Soup')]);
      expect(find.text('Запланировано'), findsOneWidget);

      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      expect(repo.updateCount, 1);
      expect(repo.updated.single.id, 'a');
      expect(repo.updated.single.done, isTrue);

      repo.completeUpdateAt(0);
      await tester.pump();
      expect(repo.loadCount, 2, reason: 'the list reloads from the server');

      repo.completeLoadAt(1, [plan('a', 'Soup').copyWith(done: true)]);
      await tester.pumpAndSettle();
      expect(find.text('Готово'), findsOneWidget);
      expect(checkbox(tester).value, isTrue);
    });

    testWidgets('the checkbox is disabled while the request is in flight', (
      tester,
    ) async {
      final repo = await openWith(tester, [plan('a', 'Soup')]);
      expect(checkbox(tester).onChanged, isNotNull);

      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      expect(checkbox(tester).onChanged, isNull);

      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      expect(repo.updateCount, 1, reason: 'a second tap sends nothing');
    });

    testWidgets('a failed update: SnackBar, the list stays, no ErrorView', (
      tester,
    ) async {
      final repo = await openWith(tester, [plan('a', 'Soup')]);

      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      repo.failUpdateAt(0, const ServerException(503));
      await tester.pump();
      await tester.pump(); // the SnackBar animates in

      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Сервер недоступен (код 503).'), findsOneWidget);
      expect(find.byType(ErrorView), findsNothing);
      expect(find.byType(MealPlanCard), findsOneWidget);
      expect(checkbox(tester).value, isFalse);
      expect(checkbox(tester).onChanged, isNotNull, reason: 'enabled again');
      expect(repo.loadCount, 1, reason: 'a failure does not reload');
    });

    testWidgets('a plan without an id: the checkbox is disabled', (
      tester,
    ) async {
      final draft = MealPlan(
        recipeId: '1',
        recipe: 'Draft',
        day: DateTime(2099, 1, 1),
        servings: 2,
        done: false,
      );
      final repo = await openWith(tester, [draft]);

      expect(checkbox(tester).onChanged, isNull);
      await tester.tap(find.byType(Checkbox));
      await tester.pump();
      expect(repo.updateCount, 0);
    });

    testWidgets('a cooked plan shows under «done» and hides under «planned»', (
      tester,
    ) async {
      final repo = FakeMealPlanRepository(plans: [plan('a', 'Soup')]);
      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();

      await tester.tap(find.byType(Checkbox));
      await tester.pumpAndSettle();
      expect((await repo.getAll()).single.done, isTrue);

      final settings = tester
          .element(find.byType(CollectionListScreen))
          .read<SettingsNotifier>();
      settings.setDefaultFilter('done');
      await tester.pump();
      expect(find.text('Soup'), findsOneWidget);

      settings.setDefaultFilter('planned');
      await tester.pump();
      expect(find.text('Soup'), findsNothing);
      expect(
        find.textContaining('Нет планов для выбранного фильтра'),
        findsOneWidget,
      );
    });
  });
}
