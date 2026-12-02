import 'package:flutter/foundation.dart' show listEquals;
import 'package:meal_planner/features/catalogue/ingredient.dart';

/// A recipe from TheMealDB (search.php / lookup.php). Immutable (R13).
///
/// The list endpoint filter.php returns only id, name and thumb, so every
/// other field is nullable and [ingredients] may be empty.
class Meal {
  const Meal({
    required this.id,
    required this.name,
    this.thumb,
    this.category,
    this.area,
    this.instructions,
    this.youtube,
    this.source,
    this.ingredients = const [],
  });

  /// R14: no `!`. A wrong type throws TypeError; the repository turns it into
  /// BadResponseException (R15). TheMealDB sends "" or " " for empty values,
  /// so blank strings become null.
  factory Meal.fromJson(Map<String, dynamic> json) => Meal(
    id: json['idMeal'] as String,
    name: json['strMeal'] as String,
    thumb: _nullIfBlank(json['strMealThumb'] as String?),
    category: _nullIfBlank(json['strCategory'] as String?),
    area: _nullIfBlank(json['strArea'] as String?),
    instructions: _nullIfBlank(json['strInstructions'] as String?),
    youtube: _nullIfBlank(json['strYoutube'] as String?),
    source: _nullIfBlank(json['strSource'] as String?),
    ingredients: List.unmodifiable(_readIngredients(json)),
  );

  /// TheMealDB documents 20 ingredient slots (strIngredient1..20 and
  /// strMeasure1..20). A 21st slot would be a schema change we handle
  /// explicitly; until then it is ignored (there is a test for that).
  static const ingredientSlots = 20;

  final String id;
  final String name;
  final String? thumb;
  final String? category;
  final String? area;
  final String? instructions;
  final String? youtube;
  final String? source;
  final List<Ingredient> ingredients;

  /// Flat to nested: pair strIngredientN with strMeasureN, skip empty slots.
  static List<Ingredient> _readIngredients(Map<String, dynamic> json) {
    final result = <Ingredient>[];
    for (var i = 1; i <= ingredientSlots; i++) {
      final name = _nullIfBlank(json['strIngredient$i'] as String?);
      if (name == null) continue;
      result.add(
        Ingredient.fromJson({
          'name': name,
          'measure': _nullIfBlank(json['strMeasure$i'] as String?),
        }),
      );
    }
    return result;
  }

  static String? _nullIfBlank(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  /// Writes the same flat shape TheMealDB sends, so it round-trips with
  /// [Meal.fromJson] and the file cache (R30) can reuse it. Ingredients
  /// beyond [ingredientSlots] cannot be represented and are dropped.
  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'idMeal': id,
      'strMeal': name,
      'strMealThumb': thumb,
      'strCategory': category,
      'strArea': area,
      'strInstructions': instructions,
      'strYoutube': youtube,
      'strSource': source,
    };
    for (var i = 0; i < ingredientSlots; i++) {
      final slot = i < ingredients.length ? ingredients[i] : null;
      json['strIngredient${i + 1}'] = slot?.name;
      json['strMeasure${i + 1}'] = slot?.measure;
    }
    return json;
  }

  /// Nullable fields take a function so they can be set to null:
  /// `copyWith(youtube: () => null)`.
  Meal copyWith({
    String? id,
    String? name,
    String? Function()? thumb,
    String? Function()? category,
    String? Function()? area,
    String? Function()? instructions,
    String? Function()? youtube,
    String? Function()? source,
    List<Ingredient>? ingredients,
  }) => Meal(
    id: id ?? this.id,
    name: name ?? this.name,
    thumb: thumb != null ? thumb() : this.thumb,
    category: category != null ? category() : this.category,
    area: area != null ? area() : this.area,
    instructions: instructions != null ? instructions() : this.instructions,
    youtube: youtube != null ? youtube() : this.youtube,
    source: source != null ? source() : this.source,
    ingredients: ingredients ?? this.ingredients,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Meal &&
          id == other.id &&
          name == other.name &&
          thumb == other.thumb &&
          category == other.category &&
          area == other.area &&
          instructions == other.instructions &&
          youtube == other.youtube &&
          source == other.source &&
          listEquals(ingredients, other.ingredients);

  @override
  int get hashCode => Object.hash(
    id,
    name,
    thumb,
    category,
    area,
    instructions,
    youtube,
    source,
    Object.hashAll(ingredients),
  );
}
