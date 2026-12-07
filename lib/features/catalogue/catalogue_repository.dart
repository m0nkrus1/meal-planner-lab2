import 'package:meal_planner/features/catalogue/meal.dart';

/// The catalogue (TheMealDB) as the rest of the app sees it. No HTTP here
/// (R10): there is an Http implementation and a deterministic Fake (R7).
abstract interface class CatalogueRepository {
  /// Meals whose name matches [query]. An empty result is an empty list.
  Future<List<Meal>> searchMeals(String query);

  /// One full meal. Throws NotFoundException when the id does not exist.
  Future<Meal> getMealById(String id);
}
