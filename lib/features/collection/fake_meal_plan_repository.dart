import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/features/collection/meal_plan.dart';
import 'package:meal_planner/features/collection/meal_plan_repository.dart';

class FakeMealPlanRepository implements MealPlanRepository {
  FakeMealPlanRepository({
    List<MealPlan> plans = const [],
    ApiException? failWith,
    bool failOnce = false,
  }) : _plans = List.of(plans),
       // ignore: prefer_initializing_formals
       _failWith = failWith,
       // ignore: prefer_initializing_formals
       _failOnce = failOnce;

  final List<MealPlan> _plans;
  ApiException? _failWith;
  final bool _failOnce;
  int callCount = 0;
  int _nextId = 1;

  void failOnDemand({ApiException error = const NoConnectionException()}) {
    _failWith = error;
  }

  void stopFailing() => _failWith = null;

  void _beforeCall() {
    callCount++;
    final error = _failWith;
    if (error == null) return;
    if (_failOnce) _failWith = null;
    throw error;
  }

  @override
  Future<List<MealPlan>> getAll() async {
    _beforeCall();
    return List.of(_plans);
  }

  @override
  Future<MealPlan> getById(String id) async {
    _beforeCall();
    final plan = _plans.where((p) => p.id == id).firstOrNull;
    if (plan == null) throw NotFoundException('Plan $id not found');
    return plan;
  }

  @override
  Future<MealPlan> create(MealPlan plan) async {
    _beforeCall();
    final newPlan = plan.copyWith(id: 'fake-${_nextId++}');
    _plans.add(newPlan);
    return newPlan;
  }

  @override
  Future<MealPlan> update(MealPlan plan) async {
    if (plan.id == null) {
      throw ArgumentError('Cannot update a plan without an id');
    }
    _beforeCall();
    final index = _plans.indexWhere((p) => p.id == plan.id);
    if (index == -1) throw NotFoundException('Plan not found');
    _plans[index] = plan;
    return plan;
  }

  @override
  Future<void> delete(String id) async {
    _beforeCall();
    final before = _plans.length;
    _plans.removeWhere((p) => p.id == id);
    if (_plans.length == before) throw NotFoundException('Plan not found');
  }
}
