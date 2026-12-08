import 'package:flutter/material.dart';
import 'package:meal_planner/core/app_shell.dart';
import 'package:meal_planner/core/dependencies.dart';
import 'package:meal_planner/core/ui/state_views.dart';
import 'package:meal_planner/features/auth/auth_notifier.dart';
import 'package:meal_planner/features/auth/auth_screen.dart';
import 'package:meal_planner/features/auth/auth_state.dart';
import 'package:provider/provider.dart';

/// Picks the screen from [AuthNotifier.state]: a loader while the token is
/// read, the login screen, or the app. No navigation: when the state changes
/// the gate rebuilds, and sign-out drops the whole AppShell with its notifiers.
class AuthGate extends StatelessWidget {
  const AuthGate({required this.deps, super.key});

  final Dependencies deps;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthNotifier>();
    return switch (auth.state) {
      AuthLoading() => const Scaffold(body: LoadingView()),
      AuthSignedOut() => const AuthScreen(),
      AuthSignedIn() => AppShell(deps: deps),
    };
  }
}
