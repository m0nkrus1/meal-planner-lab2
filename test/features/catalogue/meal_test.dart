import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/catalogue/ingredient.dart';
import 'package:meal_planner/features/catalogue/meal.dart';

/// Shaped like a TheMealDB meals[] item: flat, with "" and null in unused slots.
Map<String, dynamic> validJson() {
  final json = <String, dynamic>{
    'idMeal': '52772',
    'strMeal': 'Teriyaki Chicken Casserole',
    'strCategory': 'Chicken',
    'strArea': 'Japanese',
    'strInstructions': 'Preheat oven to 350 F.',
    'strMealThumb': 'https://www.themealdb.com/images/media/meals/x.jpg',
    'strYoutube': 'https://www.youtube.com/watch?v=4aZr5hZXP_s',
    'strSource': '',
    'strIngredient1': 'soy sauce',
    'strMeasure1': '3/4 cup',
    'strIngredient2': 'water',
    'strMeasure2': '1/2 cup',
    'strIngredient3': 'brown sugar',
    'strMeasure3': '1/4 cup',
  };
  for (var i = 4; i <= 20; i++) {
    json['strIngredient$i'] = i.isEven ? '' : null;
    json['strMeasure$i'] = i.isEven ? ' ' : null;
  }
  return json;
}

void main() {
  group('fromJson', () {
    test('reads a valid object and pairs the ingredient slots', () {
      final m = Meal.fromJson(validJson());

      expect(m.id, '52772');
      expect(m.name, 'Teriyaki Chicken Casserole');
      expect(m.category, 'Chicken');
      expect(m.area, 'Japanese');
      expect(m.youtube, startsWith('https://'));
      expect(m.ingredients, const [
        Ingredient(name: 'soy sauce', measure: '3/4 cup'),
        Ingredient(name: 'water', measure: '1/2 cup'),
        Ingredient(name: 'brown sugar', measure: '1/4 cup'),
      ]);
    });

    test('skips blank and null slots, even in the middle', () {
      final json = validJson()..['strIngredient2'] = '';

      final names = Meal.fromJson(json).ingredients.map((i) => i.name);

      expect(names, ['soy sauce', 'brown sugar']);
    });

    test('a blank measure becomes null', () {
      final json = validJson()..['strMeasure1'] = ' ';

      expect(Meal.fromJson(json).ingredients.first.measure, isNull);
    });

    test('blank and missing optional fields become null', () {
      final json = validJson()
        ..remove('strArea')
        ..['strYoutube'] = '  ';

      final m = Meal.fromJson(json);

      expect(m.source, isNull); // sent as ""
      expect(m.area, isNull); // missing
      expect(m.youtube, isNull); // blank
    });

    test('reads slot 20 and ignores a 21st slot', () {
      final json = validJson()
        ..['strIngredient20'] = 'salt'
        ..['strMeasure20'] = 'pinch'
        ..['strIngredient21'] = 'ignored';

      final ingredients = Meal.fromJson(json).ingredients;

      expect(
        ingredients.last,
        const Ingredient(name: 'salt', measure: 'pinch'),
      );
      expect(ingredients, hasLength(4));
    });

    test('a partial filter.php item has no ingredients', () {
      final m = Meal.fromJson({
        'idMeal': '1',
        'strMeal': 'Soup',
        'strMealThumb': 'https://example.com/a.jpg',
      });

      expect(m.ingredients, isEmpty);
      expect(m.instructions, isNull);
    });

    test('a wrong type throws TypeError', () {
      expect(
        () => Meal.fromJson(validJson()..['strMeal'] = 42),
        throwsA(isA<TypeError>()),
      );
      expect(
        () => Meal.fromJson(validJson()..['strIngredient1'] = 7),
        throwsA(isA<TypeError>()),
      );
      expect(
        () => Meal.fromJson(validJson()..remove('idMeal')),
        throwsA(isA<TypeError>()),
      );
    });
  });

  group('toJson', () {
    test('writes the flat TheMealDB shape', () {
      final json = Meal.fromJson(validJson()).toJson();

      expect(json['idMeal'], '52772');
      expect(json['strIngredient1'], 'soy sauce');
      expect(json['strMeasure3'], '1/4 cup');
      expect(json['strIngredient4'], isNull);
      expect(json.containsKey('strIngredient20'), isTrue);
    });

    test('round-trips a full meal and a bare one', () {
      final full = Meal.fromJson(validJson());
      const bare = Meal(id: '1', name: 'Soup');

      expect(Meal.fromJson(full.toJson()), full);
      expect(Meal.fromJson(bare.toJson()), bare);
    });
  });

  group('copyWith', () {
    test('changes one field and keeps the rest', () {
      final m = Meal.fromJson(validJson());
      final c = m.copyWith(name: 'Other');

      expect(c.name, 'Other');
      expect(c.id, m.id);
      expect(c.ingredients, m.ingredients);
    });

    test('can set a nullable field to null', () {
      final m = Meal.fromJson(validJson());

      expect(m.copyWith(youtube: () => null).youtube, isNull);
      expect(m.copyWith(name: 'Other').youtube, m.youtube);
    });
  });
}
