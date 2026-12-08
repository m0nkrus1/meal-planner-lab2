import 'package:flutter/material.dart';
import 'package:meal_planner/core/ui/state_views.dart';
import 'package:meal_planner/features/collection/collection_notifier.dart';
import 'package:meal_planner/features/collection/collection_state.dart';
import 'package:meal_planner/features/collection/meal_plan.dart';
import 'package:meal_planner/features/collection/meal_plan_card.dart';
import 'package:meal_planner/features/collection/meal_plan_form_screen.dart';
import 'package:meal_planner/features/collection/meal_plan_repository.dart';

class CollectionListScreen extends StatefulWidget {
  const CollectionListScreen(this.repo, {super.key});
  final MealPlanRepository repo;
  @override
  State<CollectionListScreen> createState() => _CollectionListScreenState();
}

class _CollectionListScreenState extends State<CollectionListScreen> {
  late final CollectionNotifier _notifier;

  @override
  void initState() {
    super.initState();
    _notifier = CollectionNotifier(widget.repo);
    _notifier.load();
  }

  @override
  void dispose() {
    _notifier.dispose();
    super.dispose();
  }

  Future<void> _openForm([MealPlan? initial]) async {
    final saved = await Navigator.push<MealPlan>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            MealPlanFormScreen(repository: widget.repo, initialPlan: initial),
      ),
    );
    if (saved != null && mounted) await _notifier.load();
  }

  Future<void> _delete(MealPlan plan) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) await _notifier.delete(plan.id!);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Моя коллекция')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
      body: ListenableBuilder(
        listenable: _notifier,
        builder: (context, _) => switch (_notifier.state) {
          CollectionLoading() => const LoadingView(),
          CollectionError(:final error) => ErrorView(
            error,
            onRetry: _notifier.load,
          ),
          CollectionEmpty() => EmptyView(
            'Планов пока нет',
            actionLabel: 'Добавить',
            onAction: () => _openForm(),
          ),
          CollectionData(:final items) => ListView.builder(
            itemCount: items.length,
            itemBuilder: (context, i) => MealPlanCard(
              items[i],
              onTap: () => _openForm(items[i]),
              onDelete: () => _delete(items[i]),
            ),
          ),
        },
      ),
    );
  }
}
