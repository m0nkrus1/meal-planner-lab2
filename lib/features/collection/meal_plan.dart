import 'package:meal_planner/features/collection/meal_status.dart';

/// One planned meal in the user's collection (MockAPI.io resource).
/// Immutable (R13); the derived [status] lives here, not in build() (R16).
class MealPlan {
  const MealPlan({
    this.id,
    required this.recipeId,
    required this.recipe,
    required this.day,
    required this.servings,
    required this.done,
    this.notes,
    this.rating,
    this.dayOfWeek,
  }) : assert(
         dayOfWeek == null || (dayOfWeek >= 1 && dayOfWeek <= 7),
         'dayOfWeek is DateTime.monday (1) .. DateTime.sunday (7)',
       );

  /// R14: no `!` anywhere. Numbers are read as `num` and converted, nullable
  /// JSON stays `T?`, the date is parsed. A failing cast throws TypeError
  /// (a bad date throws FormatException); the repository turns both into
  /// BadResponseException (R15).
  factory MealPlan.fromJson(Map<String, dynamic> json) {
    final parsed = DateTime.parse(json['day'] as String);
    return MealPlan(
      id: json['id'] as String?,
      recipeId: json['recipeId'] as String,
      recipe: json['recipe'] as String,
      // Calendar date only: a 'Z' timestamp cannot shift the day.
      day: DateTime(parsed.year, parsed.month, parsed.day),
      servings: (json['servings'] as num).toInt(),
      done: json['done'] as bool,
      notes: json['notes'] as String?,
      // JSON `4` decodes to an int; `as double` would throw. num is the fix.
      rating: (json['rating'] as num?)?.toDouble(),
      dayOfWeek: _readDayOfWeek(json['dayOfWeek']),
    );
  }

  /// Older records have no dayOfWeek: they stay null. A number outside 1..7
  /// is a broken record: FormatException, which the repository reports (R15).
  static int? _readDayOfWeek(Object? raw) {
    final value = (raw as num?)?.toInt();
    if (value == null) return null;
    if (value < DateTime.monday || value > DateTime.sunday) {
      throw FormatException('dayOfWeek out of range: $value');
    }
    return value;
  }

  /// Null until the server has created it (POST returns the id).
  final String? id;

  /// TheMealDB idMeal: links back to the catalogue detail (R27).
  final String recipeId;
  final String recipe;

  /// A local calendar date, no time of day.
  final DateTime day;
  final int servings;
  final bool done;
  final String? notes;
  final double? rating;

  /// The day of the week the user picked when adding the meal
  /// (DateTime.monday .. DateTime.sunday). Optional: plans made before it
  /// existed, or through the date form, have none.
  final int? dayOfWeek;

  /// The weekday to group and filter by: the picked one, else the date's.
  int get weekday => dayOfWeek ?? day.weekday;

  MealStatus get status => statusAt(DateTime.now());

  /// Testable: tests pass `now`, so "overdue" never depends on today's date.
  MealStatus statusAt(DateTime now) {
    if (done) return MealStatus.done;
    final today = DateTime(now.year, now.month, now.day);
    return day.isBefore(today) ? MealStatus.overdue : MealStatus.planned;
  }

  /// Nullable fields take a function so a caller can set them to null:
  /// `copyWith(rating: () => null)`. With `rating ?? this.rating`, null would
  /// mean "keep the old value" and could never clear it.
  MealPlan copyWith({
    String? id,
    String? recipeId,
    String? recipe,
    DateTime? day,
    int? servings,
    bool? done,
    String? Function()? notes,
    double? Function()? rating,
    int? Function()? dayOfWeek,
  }) => MealPlan(
    id: id ?? this.id,
    recipeId: recipeId ?? this.recipeId,
    recipe: recipe ?? this.recipe,
    day: day ?? this.day,
    servings: servings ?? this.servings,
    done: done ?? this.done,
    notes: notes != null ? notes() : this.notes,
    rating: rating != null ? rating() : this.rating,
    dayOfWeek: dayOfWeek != null ? dayOfWeek() : this.dayOfWeek,
  );

  Map<String, dynamic> toJson() => {
    if (id != null) 'id': id,
    'recipeId': recipeId,
    'recipe': recipe,
    'day': _formatDay(day),
    'servings': servings,
    'done': done,
    'notes': notes,
    'rating': rating,
    // Only when set, so records without it look exactly as before.
    if (dayOfWeek != null) 'dayOfWeek': dayOfWeek,
  };

  static String _formatDay(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '$y-$m-$dd';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MealPlan &&
          id == other.id &&
          recipeId == other.recipeId &&
          recipe == other.recipe &&
          day == other.day &&
          servings == other.servings &&
          done == other.done &&
          notes == other.notes &&
          rating == other.rating &&
          dayOfWeek == other.dayOfWeek;

  @override
  int get hashCode => Object.hash(
    id,
    recipeId,
    recipe,
    day,
    servings,
    done,
    notes,
    rating,
    dayOfWeek,
  );
}
