import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/collection/weekday.dart';

void main() {
  // 2026-12-09 is a Wednesday.
  final wednesday = DateTime(2026, 12, 9, 18, 30);

  test('the same weekday is today, without the time', () {
    expect(nextDateFor(DateTime.wednesday, wednesday), DateTime(2026, 12, 9));
  });

  test('a later weekday is later this week', () {
    expect(nextDateFor(DateTime.friday, wednesday), DateTime(2026, 12, 11));
    expect(nextDateFor(DateTime.sunday, wednesday), DateTime(2026, 12, 13));
  });

  test('an earlier weekday is next week, across a month end', () {
    expect(nextDateFor(DateTime.monday, wednesday), DateTime(2026, 12, 14));
    expect(
      nextDateFor(DateTime.tuesday, DateTime(2026, 12, 30)),
      DateTime(2027, 1, 5),
    );
  });

  test('labels cover Monday to Sunday in order', () {
    expect(weekdayShort.keys, [1, 2, 3, 4, 5, 6, 7]);
    expect(weekdayShort.values, ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс']);
    expect(weekdayLong.keys, weekdayShort.keys);
  });
}
