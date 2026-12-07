import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/catalogue/meal.dart';
import 'package:meal_planner/features/catalogue/meal_card.dart';

Widget wrap(Widget child) => MaterialApp(
  home: Scaffold(
    body: Align(alignment: Alignment.topCenter, child: child),
  ),
);

void main() {
  const full = Meal(
    id: '52772',
    name: 'Teriyaki Chicken',
    category: 'Chicken',
    area: 'Japanese',
  );

  testWidgets('shows the name and "category · area"', (tester) async {
    await tester.pumpWidget(wrap(const MealCard(full)));

    expect(find.text('Teriyaki Chicken'), findsOneWidget);
    expect(find.text('Chicken · Japanese'), findsOneWidget);
  });

  testWidgets('a partial meal has no subtitle', (tester) async {
    await tester.pumpWidget(wrap(const MealCard(Meal(id: '1', name: 'Soup'))));

    expect(find.textContaining('·'), findsNothing);
  });

  testWidgets('without a thumbnail it shows a placeholder icon', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(const MealCard(full)));

    expect(find.byIcon(Icons.restaurant), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('the thumbnail is a Hero tagged with the meal id', (
    tester,
  ) async {
    await tester.pumpWidget(wrap(const MealCard(full)));

    expect(tester.widget<Hero>(find.byType(Hero)).tag, 'meal-52772');
  });

  testWidgets('tapping calls onTap', (tester) async {
    var taps = 0;
    await tester.pumpWidget(wrap(MealCard(full, onTap: () => taps++)));

    await tester.tap(find.byType(MealCard));

    expect(taps, 1);
  });
}
