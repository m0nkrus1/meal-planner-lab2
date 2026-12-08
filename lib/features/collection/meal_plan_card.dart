import 'package:flutter/material.dart';
import 'package:meal_planner/features/collection/meal_plan.dart';
import 'package:meal_planner/features/collection/meal_status.dart';

class MealPlanCard extends StatelessWidget {
  const MealPlanCard(
    this.plan, {
    required this.onTap,
    required this.onDelete,
    super.key,
  });
  final MealPlan plan;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final statusLabel = switch (plan.status) {
      MealStatus.planned => 'Запланировано',
      MealStatus.done => 'Готово',
      MealStatus.overdue => 'Просрочено',
    };
    return Card(
      child: ListTile(
        onTap: onTap,
        title: Text(plan.recipe),
        subtitle: Text(
          '${plan.day.day.toString().padLeft(2, '0')}/${plan.day.month.toString().padLeft(2, '0')}/${plan.day.year} · ${plan.servings} порц. ${plan.rating != null ? '· ★ ${plan.rating}' : ''}',
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Chip(label: Text(statusLabel)),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Удалить',
              onPressed: onDelete,
            ),
          ],
        ),
      ),
    );
  }
}
