import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/core/ui/state_views.dart';
import 'package:meal_planner/features/catalogue/catalogue_list_screen.dart';
import 'package:meal_planner/features/catalogue/catalogue_notifier.dart';
import 'package:meal_planner/features/catalogue/catalogue_repository.dart';
import 'package:meal_planner/features/catalogue/fake_catalogue_repository.dart';
import 'package:meal_planner/features/catalogue/meal.dart';
import 'package:meal_planner/features/catalogue/meal_card.dart';
import 'package:meal_planner/features/catalogue/meal_detail_screen.dart';
import 'package:meal_planner/features/collection/collection_notifier.dart';
import 'package:meal_planner/features/collection/fake_meal_plan_repository.dart';
import 'package:meal_planner/features/collection/meal_plan_repository.dart';
import 'package:provider/provider.dart';

import 'gated_catalogue_repository.dart';
import 'memory_catalogue_cache.dart';

const soup = Meal(id: '1', name: 'Tomato Soup');
const pasta = Meal(id: '2', name: 'Arrabiata Pasta');

/// The test window is [size] logical pixels (the default is 800 x 600).
Future<void> pumpScreen(
  WidgetTester tester,
  CatalogueRepository repository, {
  Size size = const Size(800, 600),
  MemoryCatalogueCache? cache,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: ChangeNotifierProvider(
        create: (_) => CatalogueNotifier(repository, cache: cache),
        child: const CatalogueListScreen(),
      ),
    ),
  );
}

void main() {
  group('four states (R21)', () {
    testWidgets('loading while the first search is in flight', (tester) async {
      await pumpScreen(tester, GatedCatalogueRepository());

      expect(find.byType(LoadingView), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('data: one MealCard per meal', (tester) async {
      await pumpScreen(tester, FakeCatalogueRepository(meals: [soup, pasta]));
      await tester.pumpAndSettle();

      expect(find.byType(MealCard), findsNWidgets(2));
      expect(find.text('Tomato Soup'), findsOneWidget);
      expect(find.byType(LoadingView), findsNothing);
    });

    testWidgets('empty: a sentence and an action', (tester) async {
      await pumpScreen(tester, FakeCatalogueRepository(meals: []));
      await tester.pumpAndSettle();

      expect(find.byType(EmptyView), findsOneWidget);
      expect(find.text('Ничего не найдено'), findsOneWidget);
      expect(find.text('Очистить'), findsOneWidget);
    });

    testWidgets('error: Retry searches again and shows the data', (
      tester,
    ) async {
      final repo = FakeCatalogueRepository(
        meals: [soup, pasta],
        failWith: const NoConnectionException(),
        failOnce: true,
      );
      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();

      expect(find.byType(ErrorView), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.byType(MealCard), findsNothing);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.byType(ErrorView), findsNothing);
      expect(find.byType(MealCard), findsNWidgets(2));
      expect(repo.callCount, 2);
    });

    testWidgets('Очистить empties the field and searches again', (
      tester,
    ) async {
      await pumpScreen(tester, FakeCatalogueRepository(meals: [soup]));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.byType(EmptyView), findsOneWidget);

      await tester.tap(find.text('Очистить'));
      await tester.pumpAndSettle();

      expect(find.byType(EmptyView), findsNothing);
      expect(find.byType(MealCard), findsOneWidget);
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller?.text, '');
    });
  });

  group('search (R22)', () {
    testWidgets('typing is debounced: a burst of letters is one request', (
      tester,
    ) async {
      final repo = FakeCatalogueRepository(meals: [soup, pasta]);
      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();
      expect(repo.callCount, 1); // the first search

      await tester.enterText(find.byType(TextField), 's');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(find.byType(TextField), 'so');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(find.byType(TextField), 'soup');
      await tester.pump(const Duration(milliseconds: 100));
      expect(repo.callCount, 1, reason: 'still waiting for a pause');

      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(repo.callCount, 2);
      expect(find.byType(MealCard), findsOneWidget); // the final text, "soup"
      expect(find.text('Tomato Soup'), findsOneWidget);
    });

    testWidgets('Done searches at once and cancels the pending timer', (
      tester,
    ) async {
      final repo = FakeCatalogueRepository(meals: [soup, pasta]);
      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'soup');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(repo.callCount, 2);

      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(repo.callCount, 2, reason: 'the debounce timer must be cancelled');
    });

    testWidgets('pulling down refreshes the list', (tester) async {
      final repo = FakeCatalogueRepository(meals: [soup, pasta]);
      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();
      expect(repo.callCount, 1);

      await tester.fling(find.text('Tomato Soup'), const Offset(0, 300), 1000);
      await tester.pumpAndSettle();

      expect(repo.callCount, 2);
      expect(find.byType(MealCard), findsNWidgets(2));
    });
  });

  group('grid or list (R27)', () {
    Future<void> pumpData(WidgetTester tester, Size size) async {
      await pumpScreen(
        tester,
        FakeCatalogueRepository(meals: [soup, pasta]),
        size: size,
      );
      await tester.pumpAndSettle();
    }

    testWidgets('599 px: a list, no grid', (tester) async {
      await pumpData(tester, const Size(599, 800));

      expect(find.byType(ListView), findsOneWidget);
      expect(find.byType(GridView), findsNothing);
    });

    testWidgets('600 px: a grid with two columns', (tester) async {
      await pumpData(tester, const Size(600, 800));

      expect(find.byType(ListView), findsNothing);
      final grid = tester.widget<GridView>(find.byType(GridView));
      final delegate =
          grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      expect(delegate.crossAxisCount, 2);
    });

    testWidgets('800 px: still a grid, both meals visible', (tester) async {
      await pumpData(tester, const Size(800, 600));

      expect(find.byType(GridView), findsOneWidget);
      expect(find.byType(MealCard), findsNWidgets(2));
    });
  });

  group('navigation', () {
    testWidgets('tapping a card opens its detail screen, back returns', (
      tester,
    ) async {
      await pumpScreen(tester, FakeCatalogueRepository(meals: [soup, pasta]));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Tomato Soup'));
      await tester.pumpAndSettle();

      expect(find.byType(MealDetailScreen), findsOneWidget);
      final detail = tester.widget<MealDetailScreen>(
        find.byType(MealDetailScreen),
      );
      expect(detail.meal, soup);

      await tester.pageBack(); // the automatic back button (R28)
      await tester.pumpAndSettle();

      expect(find.byType(MealDetailScreen), findsNothing);
      expect(find.byType(MealCard), findsNWidgets(2));
    });
  });

  group('offline cache (R30)', () {
    const bannerText = 'Показаны сохранённые данные';

    testWidgets('no connection + cache: the banner and the cached meals', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        FakeCatalogueRepository(failWith: const NoConnectionException()),
        cache: MemoryCatalogueCache([pasta]),
      );
      await tester.pumpAndSettle();

      expect(find.byType(MaterialBanner), findsOneWidget);
      expect(find.text(bannerText), findsOneWidget);
      expect(find.text('Обновить'), findsOneWidget);
      expect(find.byType(MealCard), findsOneWidget);
      expect(find.text('Arrabiata Pasta'), findsOneWidget);
      expect(find.byType(ErrorView), findsNothing);
    });

    testWidgets('no connection, no cache: ErrorView', (tester) async {
      await pumpScreen(
        tester,
        FakeCatalogueRepository(failWith: const NoConnectionException()),
        cache: MemoryCatalogueCache(),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ErrorView), findsOneWidget);
      expect(find.byType(MaterialBanner), findsNothing);
    });

    testWidgets('a server error: ErrorView, no banner, even with a cache', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        FakeCatalogueRepository(failWith: const ServerException(500)),
        cache: MemoryCatalogueCache([pasta]),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ErrorView), findsOneWidget);
      expect(find.byType(MaterialBanner), findsNothing);
      expect(find.byType(MealCard), findsNothing);
    });

    testWidgets('fresh data: no banner', (tester) async {
      await pumpScreen(
        tester,
        FakeCatalogueRepository(meals: [soup]),
        cache: MemoryCatalogueCache([pasta]),
      );
      await tester.pumpAndSettle();

      expect(find.byType(MaterialBanner), findsNothing);
      expect(find.text('Tomato Soup'), findsOneWidget);
    });

    testWidgets('Обновить retries; back online the banner goes away', (
      tester,
    ) async {
      final repo = FakeCatalogueRepository(
        meals: [soup],
        failWith: const NoConnectionException(),
        failOnce: true,
      );
      await pumpScreen(tester, repo, cache: MemoryCatalogueCache([pasta]));
      await tester.pumpAndSettle();
      expect(find.text(bannerText), findsOneWidget);

      await tester.tap(find.text('Обновить'));
      await tester.pumpAndSettle();

      expect(find.byType(MaterialBanner), findsNothing);
      expect(find.text('Tomato Soup'), findsOneWidget);
      expect(repo.callCount, 2);
    });
  });

  group('category chips', () {
    const chicken = Meal(id: '3', name: 'Chicken Curry', category: 'Chicken');
    const cake = Meal(id: '4', name: 'Carrot Cake', category: 'Dessert');
    final menu = [chicken, cake, soup];

    testWidgets('«Все» and the five categories, «Все» selected', (
      tester,
    ) async {
      await pumpScreen(tester, FakeCatalogueRepository(meals: menu));
      await tester.pumpAndSettle();

      for (final label in ['Все', ...CatalogueListScreen.categories]) {
        expect(find.widgetWithText(ChoiceChip, label), findsOneWidget);
      }
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Все'))
            .selected,
        isTrue,
      );
      expect(find.byType(MealCard), findsNWidgets(3));
    });

    testWidgets('a category shows only its meals, without a new request', (
      tester,
    ) async {
      final repo = FakeCatalogueRepository(meals: menu);
      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ChoiceChip, 'Dessert'));
      await tester.pump();

      expect(find.byType(MealCard), findsOneWidget);
      expect(find.text('Carrot Cake'), findsOneWidget);
      expect(repo.callCount, 1);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Все'));
      await tester.pump();
      expect(find.byType(MealCard), findsNWidgets(3));
    });

    testWidgets('a category with no meals: a message and a way back', (
      tester,
    ) async {
      await pumpScreen(tester, FakeCatalogueRepository(meals: menu));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ChoiceChip, 'Beef'));
      await tester.pump();

      expect(find.text('Нет блюд в категории Beef'), findsOneWidget);
      await tester.tap(find.text('Все категории'));
      await tester.pump();
      expect(find.byType(MealCard), findsNWidgets(3));
    });
  });

  group('clear button', () {
    const clear = 'Сбросить поиск и фильтр';

    testWidgets('hidden until there is a query or a category', (tester) async {
      await pumpScreen(tester, FakeCatalogueRepository(meals: [soup]));
      await tester.pumpAndSettle();
      expect(find.byTooltip(clear), findsNothing);

      await tester.enterText(find.byType(TextField), 'so');
      await tester.pump();
      expect(find.byTooltip(clear), findsOneWidget);
      await tester.pumpAndSettle(); // let the debounce run out
    });

    testWidgets('resets the text and the category, and searches again', (
      tester,
    ) async {
      final repo = FakeCatalogueRepository(meals: [soup, pasta]);
      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'soup');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Side'));
      await tester.pump();
      final before = repo.callCount;

      await tester.tap(find.byTooltip(clear));
      await tester.pumpAndSettle();

      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        isEmpty,
      );
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Все'))
            .selected,
        isTrue,
      );
      expect(repo.callCount, before + 1);
      expect(find.byType(MealCard), findsNWidgets(2));
      expect(find.byTooltip(clear), findsNothing);
    });

    testWidgets('only a category: reset without a new request', (tester) async {
      final repo = FakeCatalogueRepository(meals: [soup]);
      await pumpScreen(tester, repo);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Beef'));
      await tester.pump();

      await tester.tap(find.byTooltip(clear));
      await tester.pumpAndSettle();

      expect(repo.callCount, 1);
      expect(find.byType(MealCard), findsOneWidget);
    });
  });

  group('add to plan', () {
    /// The catalogue under the same providers AppShell gives it.
    Future<FakeMealPlanRepository> pumpWithCollection(
      WidgetTester tester, {
      Size size = const Size(800, 600),
    }) async {
      final plans = FakeMealPlanRepository();
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: MultiProvider(
            providers: [
              Provider<MealPlanRepository>.value(value: plans),
              ChangeNotifierProvider(create: (_) => CollectionNotifier(plans)),
              ChangeNotifierProvider(
                create: (_) => CatalogueNotifier(
                  FakeCatalogueRepository(
                    meals: const [Meal(id: '9', name: 'beef and mustard pie')],
                  ),
                ),
              ),
            ],
            child: const CatalogueListScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return plans;
    }

    testWidgets('the card shows the name capitalized', (tester) async {
      await pumpWithCollection(tester);

      expect(find.text('Beef and Mustard Pie'), findsOneWidget);
    });

    testWidgets('the card button: pick a day, the plan is created for it', (
      tester,
    ) async {
      final plans = await pumpWithCollection(tester);

      await tester.tap(find.byTooltip('В план'));
      await tester.pumpAndSettle();
      expect(find.text('В какой день?'), findsOneWidget);
      await tester.tap(find.text('Ср'));
      await tester.pumpAndSettle();

      final saved = (await plans.getAll()).single;
      expect(saved.recipeId, '9');
      expect(saved.recipe, 'Beef and Mustard Pie');
      expect(saved.dayOfWeek, DateTime.wednesday);
      expect(saved.day.weekday, DateTime.wednesday);
      expect(saved.done, isFalse);
      expect(
        find.text('«Beef and Mustard Pie» добавлено в план: среда'),
        findsOneWidget,
      );
    });

    testWidgets('dismissing the day sheet creates nothing', (tester) async {
      final plans = await pumpWithCollection(tester);

      await tester.tap(find.byTooltip('В план'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10)); // the barrier
      await tester.pumpAndSettle();

      expect(await plans.getAll(), isEmpty);
    });

    testWidgets('a failed save is a SnackBar, not a broken screen', (
      tester,
    ) async {
      final plans = await pumpWithCollection(tester);
      plans.failOnDemand();

      await tester.tap(find.byTooltip('В план'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Пн'));
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.textContaining('добавлено в план'), findsNothing);
      expect(find.byType(MealCard), findsOneWidget);
    });

    testWidgets('the detail screen button adds the meal too', (tester) async {
      final plans = await pumpWithCollection(
        tester,
        size: const Size(800, 1400),
      );

      await tester.tap(find.text('Beef and Mustard Pie'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Добавить в план'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Пт'));
      await tester.pumpAndSettle();

      expect(find.byType(MealDetailScreen), findsOneWidget);
      expect((await plans.getAll()).single.dayOfWeek, DateTime.friday);
    });
  });
}
