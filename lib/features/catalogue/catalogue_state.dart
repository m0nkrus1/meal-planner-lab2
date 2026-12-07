import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/features/catalogue/meal.dart';

/// What the catalogue list can be. Screens switch on it exhaustively (R21).
///
/// Like ApiException, a sealed class and its subclasses must share a library,
/// so this file holds several classes (the documented R34 exception).
sealed class CatalogueState {
  const CatalogueState();
}

final class CatalogueLoading extends CatalogueState {
  const CatalogueLoading();
}

/// [isStale] is true when the items come from the offline cache (R30).
final class CatalogueData extends CatalogueState {
  const CatalogueData(this.items, {this.isStale = false});

  final List<Meal> items;
  final bool isStale;
}

final class CatalogueEmpty extends CatalogueState {
  const CatalogueEmpty();
}

final class CatalogueError extends CatalogueState {
  const CatalogueError(this.error);

  final ApiException error;
}
