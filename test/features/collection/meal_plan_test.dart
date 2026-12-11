import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/collection/meal_status.dart';
import 'package:meal_planner/features/collection/meal_plan.dart';

Map<String, dynamic> validJson() => {
  'id': '7',
  'recipeId': '52772',
  'recipe': 'Teriyaki Chicken Casserole',
  'day': '2026-12-05',
  'servings': 2,
  'done': false,
  'notes': 'less sugar',
  'rating': 4.5,
};

MealPlan plan({bool done = false, DateTime? day}) => MealPlan(
  recipeId: '1',
  recipe: 'Soup',
  day: day ?? DateTime(2026, 12, 5),
  servings: 2,
  done: done,
);

void main() {
  group('fromJson', () {
    test('reads a valid object', () {
      final p = MealPlan.fromJson(validJson());

      expect(p.id, '7');
      expect(p.recipeId, '52772');
      expect(p.recipe, 'Teriyaki Chicken Casserole');
      expect(p.day, DateTime(2026, 12, 5));
      expect(p.servings, 2);
      expect(p.done, isFalse);
      expect(p.notes, 'less sugar');
      expect(p.rating, 4.5);
    });

    test('null or missing notes, rating and id stay null', () {
      final json = validJson()
        ..remove('id')
        ..['notes'] = null
        ..remove('rating');

      final p = MealPlan.fromJson(json);

      expect(p.id, isNull);
      expect(p.notes, isNull);
      expect(p.rating, isNull);
    });

    test('an int rating (4) becomes 4.0 instead of throwing', () {
      final p = MealPlan.fromJson(validJson()..['rating'] = 4);

      expect(p.rating, 4.0);
      expect(p.rating, isA<double>());
    });

    test('a double servings (2.0) becomes int 2', () {
      final p = MealPlan.fromJson(validJson()..['servings'] = 2.0);

      expect(p.servings, 2);
    });

    test('a Z timestamp keeps the calendar date', () {
      final p = MealPlan.fromJson(
        validJson()..['day'] = '2026-12-05T00:00:00.000Z',
      );

      expect(p.day, DateTime(2026, 12, 5));
    });

    test('a wrong type throws TypeError', () {
      expect(
        () => MealPlan.fromJson(validJson()..['servings'] = 'two'),
        throwsA(isA<TypeError>()),
      );
      expect(
        () => MealPlan.fromJson(validJson()..['done'] = 'yes'),
        throwsA(isA<TypeError>()),
      );
    });

    test('an unparsable date throws FormatException', () {
      expect(
        () => MealPlan.fromJson(validJson()..['day'] = 'tomorrow'),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('toJson', () {
    test('writes the day as yyyy-MM-dd with padding', () {
      final json = plan(day: DateTime(2026, 1, 5)).toJson();

      expect(json['day'], '2026-01-05');
    });

    test('omits id until the server has assigned one', () {
      expect(plan().toJson().containsKey('id'), isFalse);
      expect(plan().copyWith(id: '3').toJson()['id'], '3');
    });

    test('round-trips with and without the optional fields', () {
      final full = MealPlan.fromJson(validJson());
      final bare = plan();

      expect(MealPlan.fromJson(full.toJson()), full);
      expect(MealPlan.fromJson(bare.toJson()), bare);
    });
  });

  group('status', () {
    final now = DateTime(2026, 12, 5, 23, 59);

    test('a future day is planned', () {
      expect(
        plan(day: DateTime(2026, 12, 6)).statusAt(now),
        MealStatus.planned,
      );
    });

    test('today is planned, whatever the time of day', () {
      expect(
        plan(day: DateTime(2026, 12, 5)).statusAt(now),
        MealStatus.planned,
      );
    });

    test('a past day that is not done is overdue', () {
      expect(
        plan(day: DateTime(2026, 12, 4)).statusAt(now),
        MealStatus.overdue,
      );
    });

    test('a past day that is done is done, not overdue', () {
      expect(
        plan(day: DateTime(2026, 12, 4), done: true).statusAt(now),
        MealStatus.done,
      );
    });
  });

  group('copyWith', () {
    test('changes one field and keeps the rest', () {
      final p = MealPlan.fromJson(validJson());
      final q = p.copyWith(servings: 4);

      expect(q.servings, 4);
      expect(q.recipe, p.recipe);
      expect(q.rating, p.rating);
    });

    test('can set a nullable field to null', () {
      final p = MealPlan.fromJson(validJson());
      final q = p.copyWith(rating: () => null, notes: () => null);

      expect(q.rating, isNull);
      expect(q.notes, isNull);
    });

    test('leaves nullable fields alone when they are not passed', () {
      final p = MealPlan.fromJson(validJson());

      expect(p.copyWith(done: true).rating, 4.5);
    });
  });

  group('dayOfWeek (optional)', () {
    test('missing or null in JSON stays null: old records still parse', () {
      expect(MealPlan.fromJson(validJson()).dayOfWeek, isNull);
      expect(
        MealPlan.fromJson(validJson()..['dayOfWeek'] = null).dayOfWeek,
        isNull,
      );
    });

    test('is read from JSON, an int or a num', () {
      expect(MealPlan.fromJson(validJson()..['dayOfWeek'] = 3).dayOfWeek, 3);
      expect(MealPlan.fromJson(validJson()..['dayOfWeek'] = 5.0).dayOfWeek, 5);
    });

    test('outside 1..7 is a broken record (FormatException)', () {
      expect(
        () => MealPlan.fromJson(validJson()..['dayOfWeek'] = 8),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => MealPlan.fromJson(validJson()..['dayOfWeek'] = 0),
        throwsA(isA<FormatException>()),
      );
    });

    test('toJson leaves it out when null, writes it when set', () {
      expect(plan().toJson().containsKey('dayOfWeek'), isFalse);
      expect(
        plan().copyWith(dayOfWeek: () => DateTime.friday).toJson()['dayOfWeek'],
        DateTime.friday,
      );
    });

    test('round-trips, and takes part in ==', () {
      final withDay = plan().copyWith(dayOfWeek: () => DateTime.monday);

      expect(MealPlan.fromJson(withDay.toJson()), withDay);
      expect(withDay == plan(), isFalse);
      expect(withDay.hashCode == plan().hashCode, isFalse);
    });

    test('copyWith keeps it, and can clear it', () {
      final withDay = plan().copyWith(dayOfWeek: () => DateTime.monday);

      expect(withDay.copyWith(servings: 4).dayOfWeek, DateTime.monday);
      expect(withDay.copyWith(dayOfWeek: () => null).dayOfWeek, isNull);
    });

    test('weekday is the picked day, else the date\'s weekday', () {
      // 2026-12-05 is a Saturday.
      expect(plan().weekday, DateTime.saturday);
      expect(
        plan().copyWith(dayOfWeek: () => DateTime.tuesday).weekday,
        DateTime.tuesday,
      );
    });
  });
}
