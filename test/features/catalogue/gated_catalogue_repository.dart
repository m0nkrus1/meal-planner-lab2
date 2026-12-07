import 'dart:async';

import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/features/catalogue/catalogue_repository.dart';
import 'package:meal_planner/features/catalogue/meal.dart';

/// Test double: every searchMeals() waits until the test completes it, so a
/// test can leave a request in flight, dispose the notifier, or finish
/// requests out of order.
class GatedCatalogueRepository implements CatalogueRepository {
  final List<Completer<List<Meal>>> _pending = [];

  int get pendingCount => _pending.length;

  void completeAt(int index, List<Meal> meals) =>
      _pending[index].complete(meals);

  void failAt(int index, ApiException error) =>
      _pending[index].completeError(error);

  @override
  Future<List<Meal>> searchMeals(String query) {
    final completer = Completer<List<Meal>>();
    _pending.add(completer);
    return completer.future;
  }

  @override
  Future<Meal> getMealById(String id) => throw UnimplementedError();
}
