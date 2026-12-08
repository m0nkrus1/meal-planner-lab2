import 'package:meal_planner/features/collection/meal_plan.dart';

abstract interface class MealPlanRepository {
  Future<List<MealPlan>> getAll();
  Future<MealPlan> getById(String id);
  Future<MealPlan> create(MealPlan plan);
  Future<MealPlan> update(MealPlan plan);
  Future<void> delete(String id);
}
