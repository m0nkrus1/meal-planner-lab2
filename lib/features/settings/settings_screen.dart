import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:meal_planner/features/auth/auth_notifier.dart';
import 'package:meal_planner/features/profile/profile_notifier.dart';
import 'package:meal_planner/features/profile/profile_photo.dart';
import 'package:meal_planner/features/settings/settings_notifier.dart';
import 'package:provider/provider.dart';

/// Profile photo, theme, the collection's default filter and sign-out.
/// Opened from the AppShell AppBar with push, so the AppBar has its own back
/// button (R28). Stateful only for [_signingOut] (R26); the photo's in-flight
/// flag lives in [ProfileNotifier].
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
  static const _galleryAction = 'gallery';
  static const _deleteAction = 'delete';

  bool _signingOut = false;

  /// Gallery, or Delete when there is a photo. Dismissing the sheet does
  /// nothing.
  Future<void> _showPhotoSheet() async {
    final profile = context.read<ProfileNotifier>();
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Галерея'),
              onTap: () => Navigator.pop(context, _galleryAction),
            ),
            if (profile.photoPath != null)
              ListTile(
                leading: const Icon(Icons.delete_outline),
                title: const Text('Удалить'),
                onTap: () => Navigator.pop(context, _deleteAction),
              ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    switch (action) {
      case _galleryAction:
        await _pickPhoto();
      case _deleteAction:
        profile.clearPhoto();
    }
  }

  /// R31: after the picker, the notifier says what happened; the screen
  /// shows it. Cancel in the picker leaves no error, so nothing is shown.
  Future<void> _pickPhoto() async {
    final profile = context.read<ProfileNotifier>();
    final messenger = ScaffoldMessenger.of(context);
    await profile.pickPhoto();
    if (!mounted) return;
    final error = profile.error;
    if (profile.needsSettings) {
      await _showOpenSettingsDialog(profile);
    } else if (error != null) {
      messenger.showSnackBar(SnackBar(content: Text(error)));
    }
  }

  /// permanentlyDenied: the app cannot ask again, only the system settings
  /// can give the access back.
  Future<void> _showOpenSettingsDialog(ProfileNotifier profile) async {
    final open = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Нет доступа к фото'),
        content: Text(profile.error ?? ''),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Открыть настройки'),
          ),
        ],
      ),
    );
    if (open == true) await profile.openAppSettings();
  }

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
    final picking = context.select<ProfileNotifier, bool>((p) => p.isPicking);
    final photoPath = settings.photoPath;
    return Scaffold(
      appBar: AppBar(title: const Text('Настройки')),
      body: ListView(
        children: [
          ListTile(
            key: const Key('profilePhoto'),
            leading: ProfilePhoto(path: photoPath, size: 56),
            title: const Text('Фото профиля'),
            subtitle: Text(
              photoPath != null ? 'Нажмите, чтобы изменить' : 'Не выбрано',
            ),
            // R26: disabled with a spinner while the picker is open.
            trailing: picking
                ? const SizedBox.square(
                    dimension: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : null,
            enabled: !picking,
            onTap: picking ? null : () => unawaited(_showPhotoSheet()),
          ),
          const Divider(),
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
