import 'dart:async';

import 'package:flutter/material.dart';
import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/core/routes.dart';
import 'package:meal_planner/core/ui/state_views.dart';
import 'package:meal_planner/features/collection/collection_notifier.dart';
import 'package:meal_planner/features/collection/collection_state.dart';
import 'package:meal_planner/features/collection/meal_plan.dart';
import 'package:meal_planner/features/collection/meal_plan_card.dart';
import 'package:meal_planner/features/collection/meal_plan_form_screen.dart';
import 'package:meal_planner/features/collection/meal_plan_repository.dart';
import 'package:meal_planner/features/collection/weekday.dart';
import 'package:meal_planner/features/settings/settings_notifier.dart';
import 'package:provider/provider.dart';

/// The user's collection: loading / error / empty / data (R21), create and
/// edit through the form, delete after a confirmation dialog, mark as cooked
/// with the card's checkbox (R23).
/// No AppBar here: the shared one, with sign-out, lives in AppShell.
/// The [CollectionNotifier] is provided from above (AppShell): `watch` in
/// build, `read` in callbacks (R18).
///
/// The default filter from [SettingsNotifier] (a MealStatus name, or null for
/// all) only hides cards here; the notifier still holds the whole list, so the
/// tab badge keeps counting every plan. The weekday chips work the same way:
/// a view filter on top of it, kept in this State, never in the notifier.
class CollectionListScreen extends StatefulWidget {
  const CollectionListScreen({super.key});

  @override
  State<CollectionListScreen> createState() => _CollectionListScreenState();
}

class _CollectionListScreenState extends State<CollectionListScreen> {
  /// DateTime.monday .. DateTime.sunday, or null for «Все».
  int? _weekday;

  /// Ids of plans whose «done» change is in flight: their checkbox is
  /// disabled until the server answers (R26).
  final Set<String> _togglingIds = {};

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

  /// Like addMealToPlan: the repository is called directly, so a failure is a
  /// SnackBar and the list stays on screen (notifier.update would turn the
  /// whole tab into an ErrorView). On success the list reloads, so the chip
  /// shows the server's answer, not a local guess (R23).
  Future<void> _toggleDone(MealPlan plan, bool done) async {
    final id = plan.id;
    if (id == null) return;
    // Read before the await: no BuildContext is used after the gap.
    final repository = context.read<MealPlanRepository>();
    final notifier = context.read<CollectionNotifier>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _togglingIds.add(id));
    try {
      await repository.update(plan.copyWith(done: done));
    } on ApiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(ErrorView.describe(e).$2)));
      return;
    } finally {
      if (mounted) setState(() => _togglingIds.remove(id));
    }
    unawaited(notifier.load());
  }

  @override
  Widget build(BuildContext context) {
    // R18: watch lives in build and nowhere else.
    final state = context.watch<CollectionNotifier>().state;
    final filter = context.select<SettingsNotifier, String?>(
      (s) => s.defaultFilter,
    );
    return Scaffold(
      body: _buildBody(state, filter),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Добавить план',
        onPressed: () => unawaited(_openForm()),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildBody(CollectionState state, String? filter) => switch (state) {
    CollectionLoading() => const LoadingView(),
    CollectionError(:final error) => ErrorView(error, onRetry: _retry),
    CollectionEmpty() => EmptyView(
      'Планов пока нет',
      actionLabel: 'Добавить',
      onAction: () => unawaited(_openForm()),
    ),
    CollectionData(:final items) => _buildFiltered(items, filter),
  };

  Widget _buildFiltered(List<MealPlan> items, String? filter) {
    final byStatus = filter == null
        ? items
        : items.where((p) => p.status.name == filter).toList();
    if (byStatus.isEmpty) {
      return const EmptyView(
        'Нет планов для выбранного фильтра.\nИзмените его в настройках.',
      );
    }
    final day = _weekday;
    final visible = day == null
        ? byStatus
        : byStatus.where((p) => p.weekday == day).toList();
    return Column(
      children: [
        _buildWeekdayChips(),
        Expanded(
          child: visible.isEmpty
              ? EmptyView(
                  'Нет планов на этот день (${weekdayShort[day]})',
                  actionLabel: 'Показать все',
                  onAction: () => setState(() => _weekday = null),
                )
              : _buildList(visible),
        ),
      ],
    );
  }

  /// «Все», then Пн–Вс. A Row in a horizontal scroll view, not a ListView,
  /// so the list below stays the screen's only ListView.
  Widget _buildWeekdayChips() {
    Widget chip(String label, int? day) => Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: _weekday == day,
        onSelected: (_) => setState(() => _weekday = day),
      ),
    );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: Row(
        children: [
          chip('Все', null),
          for (final MapEntry(key: day, value: label) in weekdayShort.entries)
            chip(label, day),
        ],
      ),
    );
  }

  Widget _buildList(List<MealPlan> items) {
    return ListView.builder(
      // Room under the last card for the floating action button.
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final plan = items[index];
        final id = plan.id;
        final canToggle = id != null && !_togglingIds.contains(id);
        return MealPlanCard(
          plan,
          onTap: () => unawaited(_openForm(plan)),
          onDelete: () => unawaited(_confirmDelete(plan)),
          onToggleDone: canToggle
              ? (done) => unawaited(_toggleDone(plan, done))
              : null,
        );
      },
    );
  }
}
