import 'dart:async';

import 'package:flutter/material.dart';
import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/core/ui/state_views.dart';
import 'package:meal_planner/features/collection/collection_notifier.dart';
import 'package:meal_planner/features/collection/meal_plan.dart';
import 'package:meal_planner/features/collection/meal_plan_repository.dart';
import 'package:meal_planner/features/collection/weekday.dart';
import 'package:meal_planner/features/collection/weekday_picker.dart';
import 'package:provider/provider.dart';

/// The one "add a recipe to the plan" flow, shared by the catalogue card and
/// the detail screen: pick a weekday, create the plan, tell the user, reload.
///
/// [context] must be below AppShell's providers (MealPlanRepository and
/// CollectionNotifier). Everything is read before the first await, so no
/// BuildContext is used after the gap.
///
/// The repository is called directly (as the form does) so a failure can be
/// shown as a SnackBar here, instead of turning the whole collection tab into
/// an error state.
Future<void> addMealToPlan(
  BuildContext context, {
  required String recipeId,
  required String recipe,
}) async {
  final repository = context.read<MealPlanRepository>();
  final notifier = context.read<CollectionNotifier>();
  final messenger = ScaffoldMessenger.of(context);
  final now = DateTime.now();

  final weekday = await showWeekdayPicker(
    context,
    recipe: recipe,
    today: now.weekday,
  );
  if (weekday == null) return;

  final plan = MealPlan(
    recipeId: recipeId,
    recipe: recipe,
    day: nextDateFor(weekday, now),
    servings: 2,
    done: false,
    dayOfWeek: weekday,
  );
  try {
    await repository.create(plan);
  } on ApiException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(ErrorView.describe(e).$2)));
    return;
  }
  messenger.showSnackBar(
    SnackBar(
      content: Text('«$recipe» добавлено в план: ${weekdayLong[weekday]}'),
    ),
  );
  unawaited(notifier.load());
}
