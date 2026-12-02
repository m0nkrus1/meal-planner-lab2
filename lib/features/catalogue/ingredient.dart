/// One ingredient of a meal: a name and an optional measure ("3/4 cup").
/// TheMealDB has no such object; Meal.fromJson builds it from the numbered
/// strIngredientN / strMeasureN fields, so this is the nested object R13
/// asks for.
class Ingredient {
  const Ingredient({required this.name, this.measure});

  factory Ingredient.fromJson(Map<String, dynamic> json) => Ingredient(
    name: json['name'] as String,
    measure: json['measure'] as String?,
  );

  final String name;
  final String? measure;

  /// A nullable field takes a function so it can be set to null:
  /// `copyWith(measure: () => null)`.
  Ingredient copyWith({String? name, String? Function()? measure}) =>
      Ingredient(
        name: name ?? this.name,
        measure: measure != null ? measure() : this.measure,
      );

  Map<String, dynamic> toJson() => {'name': name, 'measure': measure};

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Ingredient && name == other.name && measure == other.measure;

  @override
  int get hashCode => Object.hash(name, measure);
}
