import 'dart:convert';
import 'dart:io';

import 'package:meal_planner/features/catalogue/meal.dart';
import 'package:path_provider/path_provider.dart';

/// The last catalogue result, kept on disk for offline use (R30).
///
/// R32: the file lives in the application documents directory. The OS may
/// empty the temporary directory at any time, and this is data the user sees.
/// The format is a JSON array of [Meal.toJson], the flat TheMealDB shape.
class CatalogueCache {
  /// Tests pass a temporary [dir]; the app leaves it null.
  CatalogueCache([Directory? dir]) : _dir = dir;

  static const fileName = 'catalogue_cache.json';

  final Directory? _dir;

  Future<File> _file() async {
    final dir = _dir ?? await getApplicationDocumentsDirectory();
    return File('${dir.path}${Platform.pathSeparator}$fileName');
  }

  /// Atomic: the JSON goes to a '.tmp' file that is then renamed over the old
  /// cache, so a crash mid-write never leaves a half-written cache behind.
  /// Throws FileSystemException if the disk refuses; the caller decides.
  Future<void> write(List<Meal> meals) async {
    final file = await _file();
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(
      jsonEncode([for (final meal in meals) meal.toJson()]),
      flush: true,
    );
    await tmp.rename(file.path);
  }

  /// The cached meals, or null when there is no usable cache: no file, a file
  /// that cannot be read, invalid JSON, or JSON of the wrong shape. A broken
  /// cache is the same as no cache, never a crash (R15).
  Future<List<Meal>?> read() async {
    final file = await _file();
    if (!await file.exists()) return null;
    try {
      final decoded = jsonDecode(await file.readAsString()) as List<dynamic>;
      return [
        for (final item in decoded) Meal.fromJson(item as Map<String, dynamic>),
      ];
    } on FileSystemException {
      return null;
    } on FormatException {
      return null; // not JSON
    } on TypeError {
      return null; // JSON, but not a list of meals
    }
  }

  /// Removes the cache (tests, and a future sign-out).
  Future<void> clear() async {
    final file = await _file();
    if (await file.exists()) await file.delete();
  }
}
