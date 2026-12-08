import 'package:flutter/material.dart';
import 'package:meal_planner/core/dependencies.dart';
import 'package:meal_planner/features/catalogue/catalogue_list_screen.dart';
import 'package:meal_planner/features/collection/collection_list_screen.dart';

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
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          CatalogueListScreen(widget.deps.catalogueRepository),
          CollectionListScreen(widget.deps.collectionRepository),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.restaurant_menu),
            label: 'Каталог',
          ),
          NavigationDestination(
            icon: Icon(Icons.collections_bookmark),
            label: 'Коллекция',
          ),
        ],
      ),
    );
  }
}
