import 'package:meal_planner/core/api/api_client.dart';
import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/core/api/model_parse_exception.dart';
import 'package:meal_planner/features/catalogue/catalogue_repository.dart';
import 'package:meal_planner/features/catalogue/meal.dart';

/// TheMealDB over [ApiClient]. The client it receives must be the catalogue
/// client built WITHOUT a SecureStore (R9), see buildDependencies.
class HttpCatalogueRepository implements CatalogueRepository {
  HttpCatalogueRepository(this._api);

  final ApiClient _api;

  static const _resource = 'meal';

  @override
  Future<List<Meal>> searchMeals(String query) async {
    final body = await _api.get('/search.php', query: {'s': query});
    return _parseMeals(body);
  }

  @override
  Future<Meal> getMealById(String id) async {
    final body = await _api.get('/lookup.php', query: {'i': id});
    final meals = _parseMeals(body);
    if (meals.isEmpty) throw NotFoundException('Meal $id not found');
    return meals.first;
  }

  /// TheMealDB answers `{"meals": [...]}`, or `{"meals": null}` for no match.
  List<Meal> _parseMeals(Object? body) {
    if (body is! Map<String, dynamic>) {
      throw _bad('response', 'expected a JSON object');
    }
    final meals = body['meals'];
    if (meals == null) return const [];
    if (meals is! List<dynamic>) {
      throw _bad('meals', 'expected a list');
    }
    return [for (var i = 0; i < meals.length; i++) _parseMeal(meals[i], i)];
  }

  Meal _parseMeal(Object? item, int index) {
    final field = 'meals[$index]';
    if (item is! Map<String, dynamic>) {
      throw _bad(field, 'expected an object');
    }
    final json = item;
    return ModelParseException.guard(
      resource: _resource,
      field: field,
      parse: () => Meal.fromJson(json),
    );
  }

  BadResponseException _bad(String field, String cause) => ModelParseException(
    resource: _resource,
    field: field,
    cause: cause,
  ).toBadResponse();
}
