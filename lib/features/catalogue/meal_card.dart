import 'package:flutter/material.dart';
import 'package:meal_planner/features/catalogue/meal.dart';
import 'package:meal_planner/features/catalogue/meal_display_name.dart';

/// One meal in the catalogue list or grid: a square thumbnail and text.
/// Fixed height, so the same card works in a ListView and in a GridView.
///
/// [onAddToPlan] adds the quick "В план" button; without it the card is the
/// plain tappable card it always was.
class MealCard extends StatelessWidget {
  const MealCard(this.meal, {required this.onTap, this.onAddToPlan, super.key});

  final Meal meal;

  final VoidCallback onTap;
  final VoidCallback? onAddToPlan;

  static const _thumbSize = 104.0;

  /// Card height plus the Card's vertical margin; the grid uses it as the
  /// height of a row.
  static const extent = _thumbSize + 8;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final onAdd = onAddToPlan;
    final subtitle = [meal.category, meal.area].whereType<String>().join(' · ');
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: _thumbSize,
          child: Row(
            children: [
              // Same tag on the detail screen: the image flies across.
              Hero(tag: 'meal-${meal.id}', child: _thumb()),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        meal.displayName,
                        style: textTheme.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (subtitle.isNotEmpty)
                        Text(subtitle, style: textTheme.bodySmall),
                    ],
                  ),
                ),
              ),
              if (onAdd != null)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: IconButton(
                    tooltip: 'В план',
                    visualDensity: VisualDensity.compact,
                    color: Theme.of(context).colorScheme.primary,
                    icon: const Icon(Icons.add_circle_outline),
                    onPressed: onAdd,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _thumb() {
    const placeholder = SizedBox(
      width: _thumbSize,
      height: _thumbSize,
      child: ColoredBox(color: Colors.black12, child: Icon(Icons.restaurant)),
    );
    final url = meal.thumb;
    if (url == null) return placeholder;
    return Image.network(
      url,
      width: _thumbSize,
      height: _thumbSize,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => placeholder,
    );
  }
}
