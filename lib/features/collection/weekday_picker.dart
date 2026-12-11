import 'package:flutter/material.dart';
import 'package:meal_planner/features/collection/weekday.dart';

/// A bottom sheet with Пн–Вс. Returns the picked weekday (1..7), or null when
/// the sheet is dismissed. [today] is preselected so one tap is enough.
Future<int?> showWeekdayPicker(
  BuildContext context, {
  required String recipe,
  int? today,
}) {
  final current = today ?? DateTime.now().weekday;
  return showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'В какой день?',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(recipe, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final MapEntry(key: day, value: label)
                    in weekdayShort.entries)
                  ChoiceChip(
                    label: Text(label),
                    selected: day == current,
                    onSelected: (_) => Navigator.pop(context, day),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
