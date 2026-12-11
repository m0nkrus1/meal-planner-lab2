/// Labels for DateTime.monday (1) .. DateTime.sunday (7). One source, so the
/// picker, the filter chips and the messages always agree.
const weekdayShort = {
  DateTime.monday: 'Пн',
  DateTime.tuesday: 'Вт',
  DateTime.wednesday: 'Ср',
  DateTime.thursday: 'Чт',
  DateTime.friday: 'Пт',
  DateTime.saturday: 'Сб',
  DateTime.sunday: 'Вс',
};

/// For sentences: «добавлено в план: среда».
const weekdayLong = {
  DateTime.monday: 'понедельник',
  DateTime.tuesday: 'вторник',
  DateTime.wednesday: 'среда',
  DateTime.thursday: 'четверг',
  DateTime.friday: 'пятница',
  DateTime.saturday: 'суббота',
  DateTime.sunday: 'воскресенье',
};

/// The next calendar date that falls on [weekday], today included. A plan
/// still needs a real date (the backend and the status rules use it).
DateTime nextDateFor(int weekday, DateTime now) {
  final ahead = (weekday - now.weekday) % DateTime.daysPerWeek;
  return DateTime(now.year, now.month, now.day + ahead);
}
