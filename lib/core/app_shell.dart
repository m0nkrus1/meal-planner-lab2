import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:image_picker/image_picker.dart';
import 'package:meal_planner/core/dependencies.dart';
import 'package:meal_planner/core/routes.dart';
import 'package:meal_planner/features/about/about_screen.dart';
import 'package:meal_planner/features/auth/auth_notifier.dart';
import 'package:meal_planner/features/catalogue/catalogue_list_screen.dart';
import 'package:meal_planner/features/catalogue/catalogue_notifier.dart';
import 'package:meal_planner/features/collection/collection_badge.dart';
import 'package:meal_planner/features/collection/collection_list_screen.dart';
import 'package:meal_planner/features/collection/collection_notifier.dart';
import 'package:meal_planner/features/collection/meal_plan_repository.dart';
import 'package:meal_planner/features/profile/profile_notifier.dart';
import 'package:meal_planner/features/profile/real_image_picker.dart';
import 'package:meal_planner/features/profile/real_photo_permissions.dart';
import 'package:meal_planner/features/settings/settings_notifier.dart';
import 'package:meal_planner/features/settings/settings_screen.dart';
import 'package:provider/provider.dart';

/// Two tabs under one AppBar with the sign-out button.
///
/// The notifiers are created here, once, by Provider (R17): the screens only
/// find them (watch in build, read in callbacks, R18). Provider also disposes
/// them when the shell goes away, for example after sign-out. An IndexedStack
/// keeps both screens alive, so a search text survives a tab switch.
class AppShell extends StatefulWidget {
  const AppShell({required this.deps, super.key});

  final Dependencies deps;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  static const _titles = ['Каталог', 'Коллекция'];

  int _index = 0;

  /// R29: sign-out deletes the token. If the store cannot, the user stays
  /// signed in and is told. read before the await: no context after the gap.
  Future<void> _signOut() async {
    final auth = context.read<AuthNotifier>();
    final messenger = ScaffoldMessenger.of(context);
    try {
      await auth.signOut();
    } on PlatformException {
      messenger.showSnackBar(
        const SnackBar(content: Text('Не удалось выйти. Попробуйте ещё раз.')),
      );
    }
  }

  /// R28: a pushed route, so SettingsScreen gets the back button for free.
  /// The new route is outside this subtree, so the ProfileNotifier is handed
  /// over with `.value` ([context] must be below the MultiProvider).
  void _openSettings(BuildContext context) {
    final profile = context.read<ProfileNotifier>();
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: settingsRoute),
          builder: (context) => ChangeNotifierProvider.value(
            value: profile,
            child: const SettingsScreen(),
          ),
        ),
      ),
    );
  }

  /// R28: a pushed route, like settings. AboutScreen needs no provider.
  void _openAbout() {
    unawaited(
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: aboutRoute),
          builder: (_) => const AboutScreen(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final deps = widget.deps;
    return MultiProvider(
      providers: [
        // The form is opened on a new route, outside this subtree, so the
        // list screen hands it the repository explicitly.
        Provider<MealPlanRepository>.value(value: deps.collectionRepository),
        ChangeNotifierProvider(
          create: (_) => CatalogueNotifier(
            deps.catalogueRepository,
            cache: deps.catalogueCache,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => CollectionNotifier(deps.collectionRepository),
        ),
        // SettingsNotifier is above the MaterialApp (main.dart).
        ChangeNotifierProvider(
          create: (context) => ProfileNotifier(
            context.read<SettingsNotifier>(),
            RealImagePicker(ImagePicker()),
            const RealPhotoPermissions(),
          ),
        ),
      ],
      child: Scaffold(
        appBar: AppBar(
          title: Text(_titles[_index]),
          actions: [
            // Builder: a context below the MultiProvider.
            Builder(
              builder: (context) => IconButton(
                tooltip: 'Настройки',
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => _openSettings(context),
              ),
            ),
            IconButton(
              tooltip: 'О приложении',
              icon: const Icon(Icons.info_outline),
              onPressed: _openAbout,
            ),
            IconButton(
              tooltip: 'Выйти',
              icon: const Icon(Icons.logout),
              onPressed: () => unawaited(_signOut()),
            ),
          ],
        ),
        body: IndexedStack(
          index: _index,
          children: const [CatalogueListScreen(), CollectionListScreen()],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (index) => setState(() => _index = index),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.restaurant_menu),
              label: 'Каталог',
            ),
            NavigationDestination(
              icon: CollectionBadge(child: Icon(Icons.collections_bookmark)),
              label: 'Коллекция',
            ),
          ],
        ),
      ),
    );
  }
}
