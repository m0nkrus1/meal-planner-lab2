import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:meal_planner/features/auth/auth_notifier.dart';
import 'package:provider/provider.dart';

/// Fake sign-in: a name and a password of at least
/// [AuthNotifier.minPasswordLength] characters. The screen only validates and
/// calls [AuthNotifier.signIn]; AuthGate shows the app when the state changes.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordFocus = FocusNode();

  /// R26: true while signIn runs; the button is disabled and shows a spinner.
  bool _submitting = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  static String? _validateUsername(String? value) =>
      (value == null || value.trim().isEmpty)
      ? 'Введите имя пользователя'
      : null;

  static String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Введите пароль';
    if (value.length < AuthNotifier.minPasswordLength) {
      return 'Минимум ${AuthNotifier.minPasswordLength} символа';
    }
    return null;
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();

    // read before the await: no BuildContext is used after the gap.
    final auth = context.read<AuthNotifier>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _submitting = true);
    try {
      await auth.signIn(_usernameController.text, _passwordController.text);
    } on ArgumentError catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('${e.message}')));
    } on PlatformException {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Не удалось сохранить вход на устройстве'),
        ),
      );
    } finally {
      // After a successful sign-in AuthGate may already have removed us.
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Вход')),
      body: SafeArea(
        // R24: the form scrolls, so the keyboard never covers the button.
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _usernameController,
                  decoration: const InputDecoration(
                    labelText: 'Имя пользователя',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  autofillHints: const [AutofillHints.username],
                  textInputAction: TextInputAction.next,
                  onFieldSubmitted: (_) => _passwordFocus.requestFocus(),
                  onTapOutside: (_) => FocusScope.of(context).unfocus(),
                  validator: _validateUsername,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  focusNode: _passwordFocus,
                  decoration: const InputDecoration(
                    labelText: 'Пароль',
                    prefixIcon: Icon(Icons.lock_outline),
                  ),
                  autofillHints: const [AutofillHints.password],
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => unawaited(_submit()),
                  onTapOutside: (_) => FocusScope.of(context).unfocus(),
                  validator: _validatePassword,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _submitting ? null : () => unawaited(_submit()),
                  child: _submitting
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Войти'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
