import 'dart:async';
import 'dart:io' show FileSystemException;

import 'package:flutter/foundation.dart';
import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/features/catalogue/catalogue_cache.dart';
import 'package:meal_planner/features/catalogue/catalogue_repository.dart';
import 'package:meal_planner/features/catalogue/catalogue_state.dart';
import 'package:meal_planner/features/catalogue/meal.dart';

/// Owns the catalogue list state (R17). It knows nothing about widgets or
/// navigation: only its repository, its optional offline cache and its state.
///
/// R30: every non-empty result is saved to [CatalogueCache]. Only when there
/// is no connection does a search fall back to it, as Data with isStale. A
/// 500 or a 404 is a real answer from the server: it stays an Error.
class CatalogueNotifier extends ChangeNotifier {
  // A named parameter cannot be private, so `this._cache` is not possible.
  // ignore: prefer_initializing_formals
  CatalogueNotifier(this._repository, {CatalogueCache? cache}) : _cache = cache;

  final CatalogueRepository _repository;
  final CatalogueCache? _cache;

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
      if (meals.isEmpty) {
        // Not saved: an empty answer must not replace a good cache.
        _emit(const CatalogueEmpty());
        return;
      }
      unawaited(_saveToCache(meals));
      _emit(CatalogueData(List.unmodifiable(meals)));
    } on NoConnectionException catch (e) {
      final cached = await _cache?.read();
      if (request != _latestRequest) return;
      _emit(
        cached == null || cached.isEmpty
            ? CatalogueError(e)
            : CatalogueData(List.unmodifiable(cached), isStale: true),
      );
    } on ApiException catch (e) {
      // R30: no cache here; the server answered, the answer was an error.
      if (request != _latestRequest) return;
      _emit(CatalogueError(e));
    }
  }

  /// The cache is a bonus: a full disk must not turn a good result into an
  /// error, so a failed write only means the next offline start has less.
  Future<void> _saveToCache(List<Meal> meals) async {
    try {
      await _cache?.write(meals);
    } on FileSystemException catch (e) {
      debugPrint('Catalogue cache not saved: ${e.message}');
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
