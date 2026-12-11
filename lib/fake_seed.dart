import 'package:meal_planner/features/catalogue/ingredient.dart';
import 'package:meal_planner/features/catalogue/meal.dart';
import 'package:meal_planner/features/collection/meal_plan.dart';

/// Seed data for `--dart-define=USE_FAKES=true` (F11). No thumbnails: an
/// image URL would be a network request, and fakes mode makes none.
const fakeMeals = <Meal>[
  Meal(
    id: '52771',
    name: 'Spicy Arrabiata Penne',
    category: 'Vegetarian',
    area: 'Italian',
    instructions:
        'Boil the penne. Fry garlic and chilli in olive oil, add the '
        'tomatoes and simmer. Toss with the pasta and basil.',
    ingredients: [
      Ingredient(name: 'Penne rigate', measure: '1 pound'),
      Ingredient(name: 'Olive oil', measure: '1/4 cup'),
      Ingredient(name: 'Garlic', measure: '3 cloves'),
      Ingredient(name: 'Chopped tomatoes', measure: '1 tin'),
      Ingredient(name: 'Red chilli flakes', measure: '1/2 teaspoon'),
    ],
  ),
  Meal(
    id: '52772',
    name: 'Teriyaki Chicken Casserole',
    category: 'Chicken',
    area: 'Japanese',
    instructions:
        'Mix the sauce, pour over the chicken and vegetables, '
        'bake for 30 minutes and serve with rice.',
    ingredients: [
      Ingredient(name: 'Soy sauce', measure: '3/4 cup'),
      Ingredient(name: 'Chicken breasts', measure: '2'),
      Ingredient(name: 'Stir-fry vegetables', measure: '1 bag'),
      Ingredient(name: 'Brown rice', measure: '3 cups'),
    ],
  ),
  Meal(
    id: '52773',
    name: 'Honey Teriyaki Salmon',
    category: 'Seafood',
    area: 'Japanese',
    instructions: 'Marinate the salmon, then pan-fry until glazed.',
    ingredients: [
      Ingredient(name: 'Salmon', measure: '1 lb'),
      Ingredient(name: 'Honey', measure: '1 tablespoon'),
      Ingredient(name: 'Soy sauce', measure: '2 tablespoons'),
    ],
  ),
  Meal(
    id: '52874',
    name: 'Beef and Mustard Pie',
    category: 'Beef',
    area: 'British',
    instructions:
        'Brown the beef, add stock and mustard, top with pastry, '
        'bake until golden.',
    ingredients: [
      Ingredient(name: 'Beef', measure: '1kg'),
      Ingredient(name: 'Dijon mustard', measure: '2 tbsp'),
      Ingredient(name: 'Puff pastry', measure: '400g'),
    ],
  ),
  Meal(
    id: '52977',
    name: 'Corba',
    category: 'Side',
    area: 'Turkish',
    instructions:
        'Cook the lentils with onion, carrot and tomato paste, '
        'then blend.',
    ingredients: [
      Ingredient(name: 'Lentils', measure: '1 cup'),
      Ingredient(name: 'Onion', measure: '1 large'),
      Ingredient(name: 'Carrots', measure: '1 large'),
    ],
  ),
];

/// A few plans so the collection is not empty on first start.
List<MealPlan> fakePlans() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  return [
    MealPlan(
      id: 'seed-1',
      recipeId: '52771',
      recipe: 'Spicy Arrabiata Penne',
      day: today,
      servings: 2,
      done: false,
      notes: 'Less chilli',
    ),
    MealPlan(
      id: 'seed-2',
      recipeId: '52772',
      recipe: 'Teriyaki Chicken Casserole',
      day: today.add(const Duration(days: 1)),
      servings: 4,
      done: false,
    ),
    MealPlan(
      id: 'seed-3',
      recipeId: '52977',
      recipe: 'Corba',
      day: today.subtract(const Duration(days: 1)),
      servings: 3,
      done: true,
      rating: 4.5,
    ),
  ];
}
