import 'dart:async';

import 'package:flutter/material.dart';
import 'package:meal_planner/core/routes.dart';
import 'package:meal_planner/core/ui/state_views.dart';
import 'package:meal_planner/features/catalogue/catalogue_notifier.dart';
import 'package:meal_planner/features/catalogue/catalogue_state.dart';
import 'package:meal_planner/features/catalogue/meal.dart';
import 'package:meal_planner/features/catalogue/meal_card.dart';
import 'package:meal_planner/features/catalogue/meal_detail_screen.dart';
import 'package:provider/provider.dart';

/// The catalogue: search box, then loading / error / empty / data (R21).
/// The [CatalogueNotifier] is provided from above (AppShell); this screen only
/// finds it: `watch` in build, `read` in callbacks (R18).
class CatalogueListScreen extends StatefulWidget {
  const CatalogueListScreen({super.key});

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
    _debounce?.cancel();
    _debounce = Timer(_debounceDelay, () => _runSearch(value));
  }

  /// Done on the keyboard searches at once and drops the pending timer.
  void _onSubmitted(String value) {
    _debounce?.cancel();
    _runSearch(value);
  }

  void _retry() => unawaited(context.read<CatalogueNotifier>().search(_query));

  void _clearSearch() {
    _debounce?.cancel();
    _controller.clear();
    _runSearch(_initialQuery);
  }

  void _openDetail(Meal meal) {
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: mealDetailRoute),
          builder: (context) => MealDetailScreen(meal: meal),
        ),
      ),
    );
  }

  Widget _buildCard(Meal meal) =>
      MealCard(meal, onTap: () => _openDetail(meal));

  @override
  Widget build(BuildContext context) {
    // R18: watch lives in build and nowhere else.
    final state = context.watch<CatalogueNotifier>().state;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Каталог'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: _buildSearchField(context),
        ),
      ),
      body: _buildBody(state),
    );
  }

  Widget _buildSearchField(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: TextField(
        controller: _controller,
        textInputAction: TextInputAction.search,
        onChanged: _onQueryChanged,
        onSubmitted: _onSubmitted,
        onTapOutside: (_) => FocusScope.of(context).unfocus(),
        decoration: const InputDecoration(
          hintText: 'Поиск блюда',
          prefixIcon: Icon(Icons.search),
          filled: true,
          isDense: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(24)),
            borderSide: BorderSide.none,
          ),
        ),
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
    CatalogueData(:final items, :final isStale) => _buildData(items, isStale),
  };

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
