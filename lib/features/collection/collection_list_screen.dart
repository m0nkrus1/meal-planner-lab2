import 'dart:async';

import 'package:flutter/material.dart';
import 'package:meal_planner/core/routes.dart';
import 'package:meal_planner/core/ui/state_views.dart';
import 'package:meal_planner/features/collection/collection_notifier.dart';
import 'package:meal_planner/features/collection/collection_state.dart';
import 'package:meal_planner/features/collection/meal_plan.dart';
import 'package:meal_planner/features/collection/meal_plan_card.dart';
import 'package:meal_planner/features/collection/meal_plan_form_screen.dart';
import 'package:meal_planner/features/collection/meal_plan_repository.dart';
import 'package:provider/provider.dart';

/// The user's collection: loading / error / empty / data (R21), create and
/// edit through the form, delete after a confirmation dialog (R23).
/// No AppBar here: the shared one, with sign-out, lives in AppShell.
/// The [CollectionNotifier] is provided from above (AppShell): `watch` in
/// build, `read` in callbacks (R18).
class CollectionListScreen extends StatefulWidget {
  const CollectionListScreen({super.key});

  @override
  State<CollectionListScreen> createState() => _CollectionListScreenState();
}

class _CollectionListScreenState extends State<CollectionListScreen> {
  @override
  void initState() {
    super.initState();
    // The first load starts after the first frame, which shows Loading.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(context.read<CollectionNotifier>().load());
    });
  }

  void _retry() => unawaited(context.read<CollectionNotifier>().load());

  /// R25: the form returns the saved plan through pop. The caller checks for
  /// null (the user left without saving) and for mounted (the screen may be
  /// gone) before reloading.
  Future<void> _openForm([MealPlan? plan]) async {
    // Read before the await: no BuildContext is used after the gap.
    final repository = context.read<MealPlanRepository>();
    final notifier = context.read<CollectionNotifier>();
    final saved = await Navigator.of(context).push<MealPlan>(
      MaterialPageRoute<MealPlan>(
        settings: const RouteSettings(name: mealPlanFormRoute),
        builder: (context) =>
            MealPlanFormScreen(repository: repository, initialPlan: plan),
      ),
    );
    if (saved == null || !mounted) return;
    unawaited(notifier.load());
  }

  /// R23: delete always asks first, and the list reloads from the server.
  Future<void> _confirmDelete(MealPlan plan) async {
    final id = plan.id;
    if (id == null) return;
    final notifier = context.read<CollectionNotifier>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить?'),
        content: Text('«${plan.recipe}» будет удалён из плана.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    unawaited(notifier.delete(id));
  }

  @override
  Widget build(BuildContext context) {
    // R18: watch lives in build and nowhere else.
    final state = context.watch<CollectionNotifier>().state;
    return Scaffold(
      body: _buildBody(state),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Добавить план',
        onPressed: () => unawaited(_openForm()),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildBody(CollectionState state) => switch (state) {
    CollectionLoading() => const LoadingView(),
    CollectionError(:final error) => ErrorView(error, onRetry: _retry),
    CollectionEmpty() => EmptyView(
      'Планов пока нет',
      actionLabel: 'Добавить',
      onAction: () => unawaited(_openForm()),
    ),
    CollectionData(:final items) => _buildList(items),
  };

  Widget _buildList(List<MealPlan> items) {
    return ListView.builder(
      // Room under the last card for the floating action button.
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final plan = items[index];
        return MealPlanCard(
          plan,
          onTap: () => unawaited(_openForm(plan)),
          onDelete: () => unawaited(_confirmDelete(plan)),
        );
      },
    );
  }
}
