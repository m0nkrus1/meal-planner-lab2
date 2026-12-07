import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/core/api/model_parse_exception.dart';

int failingCast() {
  final Object value = 'x';
  return value as int;
}

void main() {
  group('ModelParseException', () {
    test('message is resource.field: cause', () {
      const e = ModelParseException(
        resource: 'meal',
        field: 'meals[0]',
        cause: 'boom',
      );

      expect(e.message, 'meal.meals[0]: boom');
      expect(e.toBadResponse().message, 'meal.meals[0]: boom');
    });

    test('guard returns the parsed value', () {
      final value = ModelParseException.guard<int>(
        resource: 'meal',
        field: 'meals[0]',
        parse: () => 7,
      );

      expect(value, 7);
    });

    test('guard turns a TypeError into BadResponseException', () {
      expect(
        () => ModelParseException.guard<int>(
          resource: 'meal',
          field: 'meals[3]',
          parse: failingCast,
        ),
        throwsA(
          isA<BadResponseException>().having(
            (e) => e.message,
            'message',
            startsWith('meal.meals[3]:'),
          ),
        ),
      );
    });

    test('guard turns a FormatException into BadResponseException', () {
      expect(
        () => ModelParseException.guard<int>(
          resource: 'meal_plan',
          field: 'day',
          parse: () => int.parse('abc'),
        ),
        throwsA(
          isA<BadResponseException>().having(
            (e) => e.message,
            'message',
            startsWith('meal_plan.day:'),
          ),
        ),
      );
    });

    test('guard does not hide other errors', () {
      expect(
        () => ModelParseException.guard<int>(
          resource: 'meal',
          field: 'meals[0]',
          parse: () => throw StateError('bug'),
        ),
        throwsA(isA<StateError>()),
      );
    });
  });
}
