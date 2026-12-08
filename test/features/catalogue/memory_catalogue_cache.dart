import 'package:meal_planner/features/catalogue/catalogue_cache.dart';
import 'package:meal_planner/features/catalogue/meal.dart';

/// A [CatalogueCache] in memory, for widget tests: real file I/O does not
/// complete inside testWidgets' fake clock. [writes] records every write the
/// moment it is made, so a test can check it without waiting for the disk.
class MemoryCatalogueCache implements CatalogueCache {
  MemoryCatalogueCache([this.meals]);

  List<Meal>? meals;
  final writes = <List<Meal>>[];

  /// When set, write() throws it (a full disk, for example).
  Object? writeError;

  @override
  Future<void> write(List<Meal> value) async {
    writes.add(value);
    final error = writeError;
    if (error != null) throw error;
    meals = value;
  }

  @override
  Future<List<Meal>?> read() async => meals;

  @override
  Future<void> clear() async => meals = null;
}
