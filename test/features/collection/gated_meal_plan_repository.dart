import 'dart:async';

import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/features/collection/meal_plan.dart';
import 'package:meal_planner/features/collection/meal_plan_repository.dart';

/// Test double: getAll(), create() and update() wait until the test completes them, so
/// a test can leave a request in flight, dispose a notifier, tap a button
/// twice, or finish requests out of order. Other methods are not needed.
class GatedMealPlanRepository implements MealPlanRepository {
  final List<Completer<List<MealPlan>>> _loads = [];
  final List<Completer<MealPlan>> _creates = [];
  final List<Completer<MealPlan>> _updates = [];

  /// What each update() was called with, in order.
  final List<MealPlan> updated = [];

  int get loadCount => _loads.length;
  int get createCount => _creates.length;
  int get updateCount => _updates.length;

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

  /// Completes the update with the plan it was called with.
  void completeUpdateAt(int index) => _updates[index].complete(updated[index]);

  void failUpdateAt(int index, ApiException error) =>
      _updates[index].completeError(error);

  @override
  Future<MealPlan> update(MealPlan plan) {
    final completer = Completer<MealPlan>();
    _updates.add(completer);
    updated.add(plan);
    return completer.future;
  }

  @override
  Future<MealPlan> getById(String id) => throw UnimplementedError();

  @override
  Future<void> delete(String id) => throw UnimplementedError();
}
