import 'package:flutter/foundation.dart';
import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/features/catalogue/catalogue_repository.dart';
import 'package:meal_planner/features/catalogue/catalogue_state.dart';

/// Owns the catalogue list state (R17). It knows nothing about widgets or
/// navigation: only its repository and its state.
class CatalogueNotifier extends ChangeNotifier {
  CatalogueNotifier(this._repository);

  final CatalogueRepository _repository;

  /// The screen starts a search in initState, so the first frame is Loading.
  CatalogueState _state = const CatalogueLoading();
  bool _disposed = false;
  int _latestRequest = 0;

  CatalogueState get state => _state;

  Future<void> search(String query) async {
    final request = ++_latestRequest;
    _emit(const CatalogueLoading());
    try {
      final meals = await _repository.searchMeals(query);
      if (request != _latestRequest) return; // a newer search took over
      _emit(
        meals.isEmpty
            ? const CatalogueEmpty()
            : CatalogueData(List.unmodifiable(meals)),
      );
    } on ApiException catch (e) {
      if (request != _latestRequest) return;
      _emit(CatalogueError(e));
    }
  }

  /// R12: a request that finishes after the screen was left must not notify.
  /// notifyListeners() on a disposed ChangeNotifier throws in debug.
  void _emit(CatalogueState next) {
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
