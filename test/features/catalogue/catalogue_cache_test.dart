import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/catalogue/catalogue_cache.dart';
import 'package:meal_planner/features/catalogue/ingredient.dart';
import 'package:meal_planner/features/catalogue/meal.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

import 'fake_path_provider.dart';

const soup = Meal(
  id: '1',
  name: 'Tomato Soup',
  thumb: 'https://img.test/soup.jpg',
  category: 'Starter',
  area: 'Italian',
  instructions: 'Boil.',
  ingredients: [Ingredient(name: 'Tomato', measure: '3')],
);
const pasta = Meal(id: '2', name: 'Arrabiata Pasta');

/// A fresh real directory per test, deleted afterwards.
Directory tempDir() {
  final dir = Directory.systemTemp.createTempSync('catalogue_cache_test');
  addTearDown(() => dir.deleteSync(recursive: true));
  return dir;
}

File cacheFile(Directory dir) =>
    File('${dir.path}${Platform.pathSeparator}${CatalogueCache.fileName}');

void main() {
  test('write then read returns the same meals', () async {
    final cache = CatalogueCache(tempDir());

    await cache.write([soup, pasta]);

    expect(await cache.read(), [soup, pasta]);
  });

  test('the file is a JSON array in the flat TheMealDB shape', () async {
    final dir = tempDir();

    await CatalogueCache(dir).write([soup]);

    final text = cacheFile(dir).readAsStringSync();
    expect(text, startsWith('['));
    expect(text, contains('"idMeal":"1"'));
    expect(text, contains('"strIngredient1":"Tomato"'));
  });

  test('read on an empty directory is null', () async {
    expect(await CatalogueCache(tempDir()).read(), isNull);
  });

  test('read on invalid JSON is null, not an exception', () async {
    final dir = tempDir();
    cacheFile(dir).writeAsStringSync('{"meals": [ broken');

    expect(await CatalogueCache(dir).read(), isNull);
  });

  test('read on JSON of the wrong shape is null (R15)', () async {
    final dir = tempDir();
    final cache = CatalogueCache(dir);

    cacheFile(dir).writeAsStringSync('{"idMeal": "1"}'); // not a list
    expect(await cache.read(), isNull);

    cacheFile(dir).writeAsStringSync('[{"idMeal": 1, "strMeal": "x"}]');
    expect(await cache.read(), isNull, reason: 'idMeal is not a String');

    cacheFile(dir).writeAsStringSync('[42]');
    expect(await cache.read(), isNull, reason: 'an item is not an object');
  });

  test('a new write replaces the old cache', () async {
    final cache = CatalogueCache(tempDir());

    await cache.write([soup, pasta]);
    await cache.write([pasta]);

    expect(await cache.read(), [pasta]);
  });

  test('write is atomic: no .tmp file is left behind', () async {
    final dir = tempDir();

    await CatalogueCache(dir).write([soup]);

    expect(dir.listSync().map((e) => e.uri.pathSegments.last), [
      CatalogueCache.fileName,
    ]);
  });

  test('clear removes the file; clearing twice is fine', () async {
    final dir = tempDir();
    final cache = CatalogueCache(dir);
    await cache.write([soup]);

    await cache.clear();
    await cache.clear();

    expect(cacheFile(dir).existsSync(), isFalse);
    expect(await cache.read(), isNull);
  });

  group('R32: the default location', () {
    late Directory documents;
    late Directory temporary;

    setUp(() {
      documents = tempDir();
      temporary = tempDir();
      final previous = PathProviderPlatform.instance;
      PathProviderPlatform.instance = FakePathProvider(
        documentsPath: documents.path,
        temporaryPath: temporary.path,
      );
      addTearDown(() => PathProviderPlatform.instance = previous);
    });

    test('without a directory it writes to the documents directory, '
        'never to the temporary one', () async {
      final cache = CatalogueCache();

      await cache.write([soup]);

      expect(cacheFile(documents).existsSync(), isTrue);
      expect(temporary.listSync(), isEmpty);
      expect(await cache.read(), [soup]);
    });
  });
}
