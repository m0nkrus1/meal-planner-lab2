import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meal_planner/core/api/api_client.dart';
import 'package:meal_planner/core/app_shell.dart';
import 'package:meal_planner/core/dependencies.dart';
import 'package:meal_planner/features/catalogue/catalogue_list_screen.dart';
import 'package:meal_planner/features/catalogue/fake_catalogue_repository.dart';
import 'package:meal_planner/features/catalogue/meal.dart';
import 'package:meal_planner/features/collection/collection_list_screen.dart';
import 'package:meal_planner/features/collection/fake_meal_plan_repository.dart';
import 'package:meal_planner/features/collection/meal_plan.dart';

/// [plans] is how many plans the fake collection starts with.
Dependencies fakeDeps({int plans = 1}) {
  final api = ApiClient(
    MockClient((_) async => http.Response('[]', 200)),
    host: 'unused.test',
  );
  return Dependencies(
    catalogueApi: api,
    collectionApi: api,
    catalogueRepository: FakeCatalogueRepository(
      meals: [const Meal(id: '1', name: 'Tomato Soup')],
    ),
    collectionRepository: FakeMealPlanRepository(
      plans: [
        for (var i = 0; i < plans; i++)
          MealPlan(
            id: 'p$i',
            recipeId: '1',
            recipe: 'Soup $i',
            day: DateTime(2099, 1, 1),
            servings: 2,
            done: false,
          ),
      ],
    ),
  );
}

Future<void> pumpShell(WidgetTester tester, {int plans = 1}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: AppShell(deps: fakeDeps(plans: plans)),
    ),
  );
  await tester.pumpAndSettle();
}

Finder inNavigationBar(Finder matching) =>
    find.descendant(of: find.byType(NavigationBar), matching: matching);

void main() {
  group('tabs', () {
    testWidgets('opens on the catalogue; the second tab shows the collection', (
      tester,
    ) async {
      await pumpShell(tester);

      expect(find.byType(CatalogueListScreen), findsOneWidget);
      expect(find.byType(CollectionListScreen), findsNothing); // offstage

      await tester.tap(find.text('Коллекция'));
      await tester.pumpAndSettle();

      expect(find.byType(CollectionListScreen), findsOneWidget);
      expect(find.byType(CatalogueListScreen), findsNothing); // offstage
      expect(find.text('Soup 0'), findsOneWidget);
    });

    testWidgets('switching tabs keeps the catalogue search text', (
      tester,
    ) async {
      await pumpShell(tester);
      await tester.enterText(find.byType(TextField), 'soup');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Коллекция'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Каталог'));
      await tester.pumpAndSettle();

      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller?.text, 'soup');
    });
  });

  group('collection badge (R18, select)', () {
    testWidgets('the badge shows the collection count', (tester) async {
      await pumpShell(tester, plans: 3);

      expect(inNavigationBar(find.text('3')), findsOneWidget);
    });

    testWidgets('two plans show 2', (tester) async {
      await pumpShell(tester, plans: 2);

      expect(inNavigationBar(find.text('2')), findsOneWidget);
    });

    testWidgets('an empty collection hides the badge label', (tester) async {
      await pumpShell(tester, plans: 0);

      final badge = tester.widget<Badge>(find.byType(Badge));
      expect(badge.isLabelVisible, isFalse);
    });

    testWidgets('the badge follows a delete in the collection tab', (
      tester,
    ) async {
      await pumpShell(tester, plans: 3);
      await tester.tap(find.text('Коллекция'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Удалить').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Удалить'));
      await tester.pumpAndSettle();

      expect(inNavigationBar(find.text('2')), findsOneWidget);
      expect(inNavigationBar(find.text('3')), findsNothing);
    });
  });
}
