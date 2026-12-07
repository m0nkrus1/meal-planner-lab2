import 'package:flutter/material.dart';
import 'package:meal_planner/features/catalogue/meal.dart';

/// One meal in the catalogue list or grid: a square thumbnail and text.
/// Fixed height, so the same card works in a ListView and in a GridView.
class MealCard extends StatelessWidget {
  const MealCard(this.meal, {this.onTap, super.key});

  final Meal meal;

  /// Null until the detail screen exists (step 4b); a null onTap has no ripple.
  final VoidCallback? onTap;

  static const _thumbSize = 104.0;

  /// Card height plus the Card's vertical margin; the grid uses it as the
  /// height of a row.
  static const extent = _thumbSize + 8;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final subtitle = [meal.category, meal.area].whereType<String>().join(' · ');
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: _thumbSize,
          child: Row(
            children: [
              // Same tag on the detail screen later: the image flies across.
              Hero(tag: 'meal-${meal.id}', child: _thumb()),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        meal.name,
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
