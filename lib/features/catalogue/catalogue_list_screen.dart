import 'dart:async';

import 'package:flutter/material.dart';
import 'package:meal_planner/core/routes.dart';
import 'package:meal_planner/core/ui/state_views.dart';
import 'package:meal_planner/features/catalogue/catalogue_notifier.dart';
import 'package:meal_planner/features/catalogue/catalogue_state.dart';
import 'package:meal_planner/features/catalogue/meal.dart';
import 'package:meal_planner/features/catalogue/meal_card.dart';
import 'package:meal_planner/features/catalogue/meal_detail_screen.dart';
import 'package:meal_planner/features/catalogue/meal_display_name.dart';
import 'package:meal_planner/features/collection/add_to_plan.dart';
import 'package:provider/provider.dart';

/// The catalogue: search box, then loading / error / empty / data (R21).
/// The [CatalogueNotifier] is provided from above (AppShell); this screen only
/// finds it: `watch` in build, `read` in callbacks (R18).
///
/// The category chips filter the loaded result on the device: the search
/// request and the notifier stay as they were, and the cache (R30) still
/// holds the whole result.
class CatalogueListScreen extends StatefulWidget {
  const CatalogueListScreen({super.key});

  /// TheMealDB category names, as Meal.category carries them.
  static const categories = [
    'Chicken',
    'Beef',
    'Dessert',
    'Vegetarian',
    'Side',
  ];

  @override
  State<CatalogueListScreen> createState() => _CatalogueListScreenState();
}

class _CatalogueListScreenState extends State<CatalogueListScreen> {
  static const _debounceDelay = Duration(milliseconds: 350);

  /// R27: a grid from this width up, a list below it.
  static const _gridBreakpoint = 600.0;

  /// What the first search asks for, and what "Очистить" goes back to.
  static const _initialQuery = '';

  final _controller = TextEditingController();
  Timer? _debounce;
  String _query = _initialQuery;

  /// One of [categories], or null for «Все».
  String? _category;

  bool get _hasFilter => _controller.text.isNotEmpty || _category != null;

  @override
  void initState() {
    super.initState();
    // The first search starts after the first frame, which shows Loading.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _runSearch(_initialQuery);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _runSearch(String query) {
    _query = query.trim();
    unawaited(context.read<CatalogueNotifier>().search(_query));
  }

  /// R22: typing waits for a pause, so a burst of letters is one request.
  void _onQueryChanged(String value) {
    setState(() {}); // shows or hides the clear button
    _debounce?.cancel();
    _debounce = Timer(_debounceDelay, () => _runSearch(value));
  }

  /// Done on the keyboard searches at once and drops the pending timer.
  void _onSubmitted(String value) {
    _debounce?.cancel();
    _runSearch(value);
  }

  void _retry() => unawaited(context.read<CatalogueNotifier>().search(_query));

  /// Resets the text and the category. A new request only if the last one
  /// was not already the initial query.
  void _clearSearch() {
    _debounce?.cancel();
    final searched = _query != _initialQuery || _controller.text.isNotEmpty;
    _controller.clear();
    setState(() => _category = null);
    if (searched) _runSearch(_initialQuery);
  }

  void _selectCategory(String? category) =>
      setState(() => _category = category);

  /// Uses this screen's context: it is below AppShell's providers, the
  /// detail route is not.
  void _addToPlan(Meal meal) => unawaited(
    addMealToPlan(context, recipeId: meal.id, recipe: meal.displayName),
  );

  void _openDetail(Meal meal) {
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: mealDetailRoute),
          builder: (_) =>
              MealDetailScreen(meal: meal, onAddToPlan: () => _addToPlan(meal)),
        ),
      ),
    );
  }

  Widget _buildCard(Meal meal) => MealCard(
    meal,
    onTap: () => _openDetail(meal),
    onAddToPlan: () => _addToPlan(meal),
  );

  @override
  Widget build(BuildContext context) {
    // R18: watch lives in build and nowhere else.
    final state = context.watch<CatalogueNotifier>().state;
    return Scaffold(
      body: Column(
        children: [
          _buildSearchField(context),
          _buildCategoryChips(),
          Expanded(child: _buildBody(state)),
        ],
      ),
    );
  }

  Widget _buildSearchField(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: TextField(
        controller: _controller,
        textInputAction: TextInputAction.search,
        onChanged: _onQueryChanged,
        onSubmitted: _onSubmitted,
        onTapOutside: (_) => FocusScope.of(context).unfocus(),
        // Border, radius and fill come from the theme (main.dart).
        decoration: InputDecoration(
          hintText: 'Поиск блюда',
          prefixIcon: const Icon(Icons.search),
          isDense: true,
          suffixIcon: _hasFilter
              ? IconButton(
                  tooltip: 'Сбросить поиск и фильтр',
                  icon: const Icon(Icons.close),
                  onPressed: _clearSearch,
                )
              : null,
        ),
      ),
    );
  }

  /// A Row in a horizontal scroll view, not a ListView: the result list stays
  /// the screen's only ListView.
  Widget _buildCategoryChips() {
    Widget chip(String label, String? category) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _category == category,
        onSelected: (_) => _selectCategory(category),
      ),
    );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          chip('Все', null),
          for (final category in CatalogueListScreen.categories)
            chip(category, category),
        ],
      ),
    );
  }

  Widget _buildBody(CatalogueState state) => switch (state) {
    CatalogueLoading() => const LoadingView(),
    CatalogueError(:final error) => ErrorView(error, onRetry: _retry),
    CatalogueEmpty() => EmptyView(
      'Ничего не найдено',
      actionLabel: 'Очистить',
      onAction: _clearSearch,
    ),
    CatalogueData(:final items, :final isStale) => _buildFiltered(
      items,
      isStale,
    ),
  };

  Widget _buildFiltered(List<Meal> items, bool isStale) {
    final category = _category;
    if (category == null) return _buildData(items, isStale);
    final visible = items.where((m) => m.category == category).toList();
    if (visible.isEmpty) {
      return EmptyView(
        'Нет блюд в категории $category',
        actionLabel: 'Все категории',
        onAction: () => _selectCategory(null),
      );
    }
    return _buildData(visible, isStale);
  }

  Widget _buildData(List<Meal> items, bool isStale) {
    return Column(
      children: [
        if (isStale)
          MaterialBanner(
            content: const Text('Показаны сохранённые данные'),
            actions: [
              TextButton(onPressed: _retry, child: const Text('Обновить')),
            ],
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => context.read<CatalogueNotifier>().search(_query),
            child: LayoutBuilder(
              builder: (context, constraints) =>
                  constraints.maxWidth >= _gridBreakpoint
                  ? _buildGrid(items)
                  : _buildList(items),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildList(List<Meal> items) {
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(8),
      itemCount: items.length,
      itemBuilder: (context, index) => _buildCard(items[index]),
    );
  }

  Widget _buildGrid(List<Meal> items) {
    return GridView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisExtent: MealCard.extent,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) => _buildCard(items[index]),
    );
  }
}
