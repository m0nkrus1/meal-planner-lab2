import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/features/catalogue/catalogue_repository.dart';
import 'package:meal_planner/features/catalogue/meal.dart';

/// Deterministic, offline catalogue for tests and USE_FAKES (R7, R19).
/// Same input, same output, seed order kept, and it can fail on demand.
class FakeCatalogueRepository implements CatalogueRepository {
  /// [failWith] makes every call throw that exception; with [failOnce] only
  /// the first call fails and the next ones succeed.
  FakeCatalogueRepository({
    List<Meal> meals = const [],
    ApiException? failWith,
    bool failOnce = false,
  }) : _meals = List.of(meals),
       // ignore: prefer_initializing_formals
       _failWith = failWith,
       // ignore: prefer_initializing_formals
       _failOnce = failOnce;

  final List<Meal> _meals;
  ApiException? _failWith;
  bool _failOnce;

  /// Calls made so far (failed ones included): lets tests count requests.
  int callCount = 0;

  /// Make the next call(s) fail. With [once] only one call fails.
  void failOnDemand({
    ApiException error = const NoConnectionException(),
    bool once = false,
  }) {
    _failWith = error;
    _failOnce = once;
  }

  void stopFailing() {
    _failWith = null;
    _failOnce = false;
  }

  @override
  Future<List<Meal>> searchMeals(String query) async {
    _beforeCall();
    final needle = query.trim().toLowerCase();
    return [
      for (final meal in _meals)
        if (meal.name.toLowerCase().contains(needle)) meal,
    ];
  }

  @override
  Future<Meal> getMealById(String id) async {
    _beforeCall();
    for (final meal in _meals) {
      if (meal.id == id) return meal;
    }
    throw NotFoundException('Meal $id not found');
  }

  void _beforeCall() {
    callCount++;
    final error = _failWith;
    if (error == null) return;
    if (_failOnce) _failWith = null;
    throw error;
  }
}
