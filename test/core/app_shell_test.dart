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

Dependencies fakeDeps() {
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
        MealPlan(
          id: 'a',
          recipeId: '1',
          recipe: 'Soup',
          day: DateTime(2099, 1, 1),
          servings: 2,
          done: false,
        ),
      ],
    ),
  );
}

void main() {
  testWidgets('opens on the catalogue; the second tab shows the collection', (
    tester,
  ) async {
    await tester.pumpWidget(MaterialApp(home: AppShell(deps: fakeDeps())));
    await tester.pumpAndSettle();

    expect(find.byType(CatalogueListScreen), findsOneWidget);
    expect(find.byType(CollectionListScreen), findsNothing); // offstage

    await tester.tap(find.text('Коллекция'));
    await tester.pumpAndSettle();

    expect(find.byType(CollectionListScreen), findsOneWidget);
    expect(find.byType(CatalogueListScreen), findsNothing); // offstage
    expect(find.text('Soup'), findsOneWidget);
  });

  testWidgets('switching tabs keeps the catalogue search text', (tester) async {
    await tester.pumpWidget(MaterialApp(home: AppShell(deps: fakeDeps())));
    await tester.pumpAndSettle();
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
}
