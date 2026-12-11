import 'package:meal_planner/features/catalogue/meal.dart';

/// Display only: [Meal.name] and its JSON stay exactly as TheMealDB sent
/// them. TheMealDB mixes cases ("Chicken & mushroom Hotpot"), so the card
/// and the detail title show every word capitalized, except short joining
/// words in the middle. Letters already upper case (BBQ) are kept.
extension MealDisplayName on Meal {
  String get displayName => capitalizeTitle(name);
}

const _joiners = {'and', 'with', 'in', 'of', 'a', 'the', 'or', 'on', 'au'};

String capitalizeTitle(String text) {
  final words = text.trim().split(RegExp(r'\s+'));
  return [
    for (var i = 0; i < words.length; i++)
      i > 0 && _joiners.contains(words[i].toLowerCase())
          ? words[i].toLowerCase()
          : _capitalize(words[i]),
  ].join(' ');
}

String _capitalize(String word) =>
    word.isEmpty ? word : word[0].toUpperCase() + word.substring(1);
