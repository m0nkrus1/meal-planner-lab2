import 'package:flutter/foundation.dart';
import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/features/collection/collection_state.dart';
import 'package:meal_planner/features/collection/meal_plan.dart';
import 'package:meal_planner/features/collection/meal_plan_repository.dart';

/// Owns the collection list state (R17). It knows nothing about widgets or
/// navigation: only its repository and its state.
///
/// After every change the list is reloaded, so it shows the server's answer,
/// not a local guess (R23).
class CollectionNotifier extends ChangeNotifier {
  CollectionNotifier(this._repository);

  final MealPlanRepository _repository;

  /// The screen calls load() in initState, so the first frame is Loading.
  CollectionState _state = const CollectionLoading();
  bool _disposed = false;
  int _latestRequest = 0;

  CollectionState get state => _state;

  /// How many plans the loaded list has (0 while loading, empty or failed).
  /// The tab badge selects just this number (R18).
  int get count => switch (_state) {
    CollectionData(:final items) => items.length,
    CollectionLoading() || CollectionEmpty() || CollectionError() => 0,
  };

  Future<void> load() async {
    final request = ++_latestRequest;
    _emit(const CollectionLoading());
    try {
      final plans = await _repository.getAll();
      if (request != _latestRequest) return; // a newer load took over
      _emit(
        plans.isEmpty
            ? const CollectionEmpty()
            : CollectionData(List.unmodifiable(plans)),
      );
    } on ApiException catch (e) {
      if (request != _latestRequest) return;
      _emit(CollectionError(e));
    }
  }

  Future<void> create(MealPlan plan) => _change(() => _repository.create(plan));

  Future<void> update(MealPlan plan) => _change(() => _repository.update(plan));

  Future<void> delete(String id) => _change(() => _repository.delete(id));

  /// Runs a change on the server, then reloads. A failed change shows the
  /// error state; its Retry reloads the list.
  Future<void> _change(Future<void> Function() action) async {
    try {
      await action();
    } on ApiException catch (e) {
      _emit(CollectionError(e));
      return;
    }
    if (_disposed) return;
    await load();
  }

  /// R12: a request that finishes after the screen was left must not notify.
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
