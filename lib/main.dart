import 'dart:async';

import 'package:flutter/material.dart';
import 'package:meal_planner/core/api/secure_store.dart';
import 'package:meal_planner/core/dependencies.dart';
import 'package:meal_planner/core/storage/secure_storage.dart';
import 'package:meal_planner/features/auth/auth_gate.dart';
import 'package:meal_planner/features/auth/auth_notifier.dart';
import 'package:provider/provider.dart';

const _mealDbHost = 'www.themealdb.com';

// TODO(step 7): move the hosts into lib/core/env.dart (R41).
const _mockApiHost = '6b16806e4dc1db2e1e177ff2.mockapi.io';

/// Composition root: the one place that wires the app together (R19).
/// The same [SecureStorage] goes to ApiClient (it adds the Bearer header, R9)
/// and to AuthNotifier (it writes and deletes the token, R29).
void main() {
  final storage = SecureStorage();
  final deps = buildDependencies(
    mealDbHost: _mealDbHost,
    apiHost: _mockApiHost,
    storage: storage,
  );
  runApp(MealPlannerApp(deps: deps, storage: storage));
}

class MealPlannerApp extends StatelessWidget {
  const MealPlannerApp({required this.deps, required this.storage, super.key});

  final Dependencies deps;
  final SecureStore storage;

  @override
  Widget build(BuildContext context) {
    // AuthNotifier sits above the MaterialApp, so every route can find it.
    return ChangeNotifierProvider(
      create: (_) {
        final auth = AuthNotifier(storage);
        unawaited(auth.load()); // reads the token; AuthGate shows a loader
        return auth;
      },
      child: MaterialApp(
        title: 'Meal Planner',
        theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.green),
        home: AuthGate(deps: deps),
      ),
    );
  }
}
