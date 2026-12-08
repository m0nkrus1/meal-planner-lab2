import 'package:flutter/material.dart';
import 'package:meal_planner/core/app_shell.dart';
import 'package:meal_planner/core/dependencies.dart';

const _mealDbHost = 'www.themealdb.com';

// TODO(step 7): move the hosts into lib/core/env.dart (R41).
const _mockApiHost = '6b16806e4dc1db2e1e177ff2.mockapi.io';

/// Composition root: the one place that wires the app together (R19).
/// No SecureStore yet (login comes in step 6), so no Bearer token is sent.
void main() {
  final deps = buildDependencies(
    mealDbHost: _mealDbHost,
    apiHost: _mockApiHost,
  );
  runApp(MealPlannerApp(deps: deps));
}

class MealPlannerApp extends StatelessWidget {
  const MealPlannerApp({required this.deps, super.key});

  final Dependencies deps;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Meal Planner',
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.green),
      home: AppShell(deps: deps),
    );
  }
}
