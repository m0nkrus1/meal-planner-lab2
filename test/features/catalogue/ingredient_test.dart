import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/catalogue/ingredient.dart';

void main() {
  group('Ingredient', () {
    test('fromJson reads name and measure', () {
      final i = Ingredient.fromJson({
        'name': 'soy sauce',
        'measure': '3/4 cup',
      });

      expect(i.name, 'soy sauce');
      expect(i.measure, '3/4 cup');
    });

    test('a null or missing measure stays null', () {
      expect(
        Ingredient.fromJson({'name': 'salt', 'measure': null}).measure,
        isNull,
      );
      expect(Ingredient.fromJson({'name': 'salt'}).measure, isNull);
    });

    test('a wrong type throws TypeError', () {
      expect(
        () => Ingredient.fromJson({'name': 5, 'measure': '1 cup'}),
        throwsA(isA<TypeError>()),
      );
      expect(
        () => Ingredient.fromJson({'name': 'salt', 'measure': 1}),
        throwsA(isA<TypeError>()),
      );
    });

    test('toJson round-trips with and without a measure', () {
      const withMeasure = Ingredient(name: 'water', measure: '1/2 cup');
      const without = Ingredient(name: 'salt');

      expect(Ingredient.fromJson(withMeasure.toJson()), withMeasure);
      expect(Ingredient.fromJson(without.toJson()), without);
    });

    test('copyWith can clear the measure', () {
      const i = Ingredient(name: 'water', measure: '1 cup');

      expect(i.copyWith(measure: () => null).measure, isNull);
      expect(i.copyWith(name: 'milk').measure, '1 cup');
    });
  });
}
