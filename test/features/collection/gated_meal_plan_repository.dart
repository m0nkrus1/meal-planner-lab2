import 'dart:async';

import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/features/collection/meal_plan.dart';
import 'package:meal_planner/features/collection/meal_plan_repository.dart';

/// Test double: getAll() and create() wait until the test completes them, so
/// a test can leave a request in flight, dispose a notifier, tap a button
/// twice, or finish requests out of order. Other methods are not needed.
class GatedMealPlanRepository implements MealPlanRepository {
  final List<Completer<List<MealPlan>>> _loads = [];
  final List<Completer<MealPlan>> _creates = [];

  int get loadCount => _loads.length;
  int get createCount => _creates.length;

  void completeLoadAt(int index, List<MealPlan> plans) =>
      _loads[index].complete(plans);

  void failLoadAt(int index, ApiException error) =>
      _loads[index].completeError(error);

  void completeCreateAt(int index, MealPlan plan) =>
      _creates[index].complete(plan);

  @override
  Future<List<MealPlan>> getAll() {
    final completer = Completer<List<MealPlan>>();
    _loads.add(completer);
    return completer.future;
  }

  @override
  Future<MealPlan> create(MealPlan plan) {
    final completer = Completer<MealPlan>();
    _creates.add(completer);
    return completer.future;
  }

  @override
  Future<MealPlan> getById(String id) => throw UnimplementedError();

  @override
  Future<MealPlan> update(MealPlan plan) => throw UnimplementedError();

  @override
  Future<void> delete(String id) => throw UnimplementedError();
}
