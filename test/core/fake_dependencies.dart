import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:meal_planner/core/api/api_client.dart';
import 'package:meal_planner/core/dependencies.dart';
import 'package:meal_planner/features/catalogue/fake_catalogue_repository.dart';
import 'package:meal_planner/features/catalogue/meal.dart';
import 'package:meal_planner/features/collection/fake_meal_plan_repository.dart';
import 'package:meal_planner/features/collection/meal_plan.dart';

import '../features/catalogue/memory_catalogue_cache.dart';

/// The whole app over fakes: no network, no disk. [plans] is how many plans the fake
/// collection starts with (named "Soup 0", "Soup 1", ...).
Dependencies fakeDependencies({int plans = 1}) {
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
    catalogueCache: MemoryCatalogueCache(),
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
