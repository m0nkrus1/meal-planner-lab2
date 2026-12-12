import 'package:flutter/material.dart';
import 'package:meal_planner/features/collection/meal_plan.dart';
import 'package:meal_planner/features/collection/meal_status.dart';

/// One plan in the collection list. The leading checkbox marks it as cooked;
/// [onToggleDone] is null while that cannot happen (a request is in flight,
/// or the plan has no id yet), and the checkbox is then disabled (R26).
class MealPlanCard extends StatelessWidget {
  const MealPlanCard(
    this.plan, {
    required this.onTap,
    required this.onDelete,
    this.onToggleDone,
    super.key,
  });
  final MealPlan plan;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final ValueChanged<bool>? onToggleDone;

  static const toggleDoneLabel = 'Отметить приготовленным';

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: _buildCheckbox(),
        title: Text(
          plan.recipe,
          // Struck through like a ticked ingredient on the detail screen.
          style: plan.done
              ? const TextStyle(decoration: TextDecoration.lineThrough)
              : null,
        ),
        subtitle: Text(
          '${plan.day.day.toString().padLeft(2, '0')}/${plan.day.month.toString().padLeft(2, '0')}/${plan.day.year} · ${plan.servings} порц. ${plan.rating != null ? '· ★ ${plan.rating}' : ''}',
        ),
        trailing: _buildTrailing(),
      ),
    );
  }

  Widget _buildCheckbox() {
    final toggle = onToggleDone;
    return Tooltip(
      message: toggleDoneLabel,
      child: Checkbox(
        value: plan.done,
        onChanged: toggle == null ? null : (v) => toggle(v ?? false),
      ),
    );
  }

  Widget _buildTrailing() {
    final statusLabel = switch (plan.status) {
      MealStatus.planned => 'Запланировано',
      MealStatus.done => 'Готово',
      MealStatus.overdue => 'Просрочено',
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Chip(label: Text(statusLabel)),
        IconButton(
          icon: const Icon(Icons.delete_outline),
          tooltip: 'Удалить',
          onPressed: onDelete,
        ),
      ],
    );
  }
}
