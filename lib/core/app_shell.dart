import 'package:flutter/material.dart';
import 'package:meal_planner/core/dependencies.dart';
import 'package:meal_planner/features/catalogue/catalogue_list_screen.dart';
import 'package:meal_planner/features/catalogue/catalogue_notifier.dart';
import 'package:meal_planner/features/collection/collection_badge.dart';
import 'package:meal_planner/features/collection/collection_list_screen.dart';
import 'package:meal_planner/features/collection/collection_notifier.dart';
import 'package:meal_planner/features/collection/meal_plan_repository.dart';
import 'package:provider/provider.dart';

/// Two tabs: the catalogue and the user's collection.
///
/// The notifiers are created here, once, by Provider (R17): the screens only
/// find them (watch in build, read in callbacks, R18). Provider also disposes
/// them when the shell goes away. An IndexedStack keeps both screens alive, so
/// a search text or a scroll position survives a tab switch.
class AppShell extends StatefulWidget {
  const AppShell({required this.deps, super.key});

  final Dependencies deps;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final deps = widget.deps;
    return MultiProvider(
      providers: [
        // The form is opened on a new route, outside this subtree, so the
        // list screen hands it the repository explicitly.
        Provider<MealPlanRepository>.value(value: deps.collectionRepository),
        ChangeNotifierProvider(
          create: (_) => CatalogueNotifier(deps.catalogueRepository),
        ),
        ChangeNotifierProvider(
          create: (_) => CollectionNotifier(deps.collectionRepository),
        ),
      ],
      child: Scaffold(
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
