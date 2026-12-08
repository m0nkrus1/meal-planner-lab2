import 'package:meal_planner/core/api/api_client.dart';
import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/core/api/model_parse_exception.dart';
import 'package:meal_planner/features/collection/meal_plan.dart';
import 'package:meal_planner/features/collection/meal_plan_repository.dart';

class HttpMealPlanRepository implements MealPlanRepository {
  HttpMealPlanRepository(this._api);
  final ApiClient _api;
  static const _resource = 'meal_plan';

  @override
  Future<List<MealPlan>> getAll() async {
    final body = await _api.get('/meat-plans');
    if (body == null) return [];
    if (body is! List) {
      throw BadResponseException('$_resource: expected a list');
    }
    return [
      for (var i = 0; i < body.length; i++)
        ModelParseException.guard(
          resource: _resource,
          field: 'items[$i]',
          parse: () => MealPlan.fromJson(body[i] as Map<String, dynamic>),
        ),
    ];
  }

  @override
  Future<MealPlan> getById(String id) async {
    final body = await _api.get('/meat-plans/$id');
    return ModelParseException.guard(
      resource: _resource,
      field: 'item',
      parse: () => MealPlan.fromJson(body as Map<String, dynamic>),
    );
  }

  @override
  Future<MealPlan> create(MealPlan plan) async {
    final json = plan.toJson()..remove('id');
    final body = await _api.post('/meat-plans', body: json);
    return ModelParseException.guard(
      resource: _resource,
      field: 'item',
      parse: () => MealPlan.fromJson(body as Map<String, dynamic>),
    );
  }

  @override
  Future<MealPlan> update(MealPlan plan) async {
    if (plan.id == null) {
      throw ArgumentError('Cannot update a plan without an id');
    }
    final body = await _api.put('/meat-plans/${plan.id}', body: plan.toJson());
    return ModelParseException.guard(
      resource: _resource,
      field: 'item',
      parse: () => MealPlan.fromJson(body as Map<String, dynamic>),
    );
  }

  @override
  Future<void> delete(String id) async {
    await _api.delete('/meat-plans/$id');
  }
}
