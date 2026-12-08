import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/features/collection/meal_plan.dart';

sealed class CollectionState {
  const CollectionState();
}

final class CollectionLoading extends CollectionState {
  const CollectionLoading();
}

final class CollectionData extends CollectionState {
  const CollectionData(this.items);
  final List<MealPlan> items;
}

final class CollectionEmpty extends CollectionState {
  const CollectionEmpty();
}

final class CollectionError extends CollectionState {
  const CollectionError(this.error);
  final ApiException error;
}
