import 'package:flutter/foundation.dart';
import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/features/collection/collection_state.dart';
import 'package:meal_planner/features/collection/meal_plan.dart';
import 'package:meal_planner/features/collection/meal_plan_repository.dart';

class CollectionNotifier extends ChangeNotifier {
  CollectionNotifier(this._repo);
  final MealPlanRepository _repo;
  CollectionState _state = const CollectionLoading();
  bool _disposed = false;
  int _latestRequest = 0;

  CollectionState get state => _state;

  Future<void> load() async {
    final req = ++_latestRequest;
    _emit(const CollectionLoading());
    try {
      final items = await _repo.getAll();
      if (req != _latestRequest) return;
      _emit(items.isEmpty ? const CollectionEmpty() : CollectionData(items));
    } on ApiException catch (e) {
      if (req != _latestRequest) return;
      _emit(CollectionError(e));
    }
  }

  Future<void> create(MealPlan plan) async {
    try {
      await _repo.create(plan);
      await load();
    } on ApiException catch (e) {
      _emit(CollectionError(e));
    }
  }

  Future<void> update(MealPlan plan) async {
    try {
      await _repo.update(plan);
      await load();
    } on ApiException catch (e) {
      _emit(CollectionError(e));
    }
  }

  Future<void> delete(String id) async {
    try {
      await _repo.delete(id);
      await load();
    } on ApiException catch (e) {
      _emit(CollectionError(e));
    }
  }

  void _emit(CollectionState next) {
    if (_disposed) return;
    _state = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
