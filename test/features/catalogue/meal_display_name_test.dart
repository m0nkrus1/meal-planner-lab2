import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/catalogue/meal.dart';
import 'package:meal_planner/features/catalogue/meal_display_name.dart';

void main() {
  test('capitalizes every word', () {
    expect(
      capitalizeTitle('teriyaki chicken casserole'),
      'Teriyaki Chicken Casserole',
    );
  });

  test('joining words in the middle stay lower case', () {
    expect(capitalizeTitle('Beef And Mustard pie'), 'Beef and Mustard Pie');
    expect(capitalizeTitle('the best soup'), 'The Best Soup');
  });

  test('keeps letters that are already upper case, and symbols', () {
    expect(capitalizeTitle('BBQ ribs & corn'), 'BBQ Ribs & Corn');
  });

  test('extra spaces collapse; empty stays empty', () {
    expect(capitalizeTitle('  tomato   soup '), 'Tomato Soup');
    expect(capitalizeTitle(''), '');
  });

  test('displayName reads Meal.name and leaves it as it was', () {
    const meal = Meal(id: '1', name: 'apple frangipan tart');

    expect(meal.displayName, 'Apple Frangipan Tart');
    expect(meal.name, 'apple frangipan tart');
  });
}
