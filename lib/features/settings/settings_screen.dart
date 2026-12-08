import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:meal_planner/features/auth/auth_notifier.dart';
import 'package:meal_planner/features/settings/settings_notifier.dart';
import 'package:provider/provider.dart';

/// Theme, the collection's default filter and sign-out. Opened from the
/// AppShell AppBar with push, so the AppBar has its own back button (R28).
/// Stateful only for [_signingOut] (R26).
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  /// The labels of the filter dropdown; null means all plans.
  static const filterLabels = <String?, String>{
    null: 'Все',
    'planned': 'Запланированы',
    'done': 'Готово',
    'overdue': 'Просрочено',
  };

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _signingOut = false;

  Future<void> _signOut() async {
    // read before any await: no BuildContext is used after the gap.
    final auth = context.read<AuthNotifier>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Выйти из аккаунта?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Выйти'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _signingOut = true);
    try {
      await auth.signOut();
      // AuthGate (the first route) now shows the login screen; this route
      // sits above it, so close it.
      navigator.popUntil((route) => route.isFirst);
    } on PlatformException {
      messenger.showSnackBar(
        const SnackBar(content: Text('Не удалось выйти. Попробуйте ещё раз.')),
      );
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // R18: watch in build, read in callbacks.
    final settings = context.watch<SettingsNotifier>();
    return Scaffold(
      appBar: AppBar(title: const Text('Настройки')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('Тёмная тема'),
            secondary: const Icon(Icons.dark_mode_outlined),
            value: settings.themeMode == ThemeMode.dark,
            onChanged: (dark) => context.read<SettingsNotifier>().setThemeMode(
              dark ? ThemeMode.dark : ThemeMode.light,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.filter_list),
            title: const Text('Фильтр по умолчанию'),
            subtitle: const Text('Какие планы показывает коллекция'),
            trailing: DropdownButton<String?>(
              key: const Key('defaultFilter'),
              value: settings.defaultFilter,
              items: [
                for (final MapEntry(:key, :value)
                    in SettingsScreen.filterLabels.entries)
                  DropdownMenuItem<String?>(value: key, child: Text(value)),
              ],
              onChanged: (filter) =>
                  context.read<SettingsNotifier>().setDefaultFilter(filter),
            ),
          ),
          const Divider(),
          const ListTile(title: Text('Аккаунт'), dense: true),
          ListTile(
            leading: _signingOut
                ? const SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.logout),
            title: const Text('Выйти'),
            enabled: !_signingOut,
            onTap: _signingOut ? null : () => unawaited(_signOut()),
          ),
        ],
      ),
    );
  }
}
