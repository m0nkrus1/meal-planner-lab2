import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/catalogue/meal.dart';
import 'package:meal_planner/features/catalogue/meal_card.dart';

Future<void> pumpCard(WidgetTester tester, Meal meal, {VoidCallback? onTap}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: MealCard(meal, onTap: onTap ?? () {}),
        ),
      ),
    ),
  );
}

void main() {
  const full = Meal(
    id: '52772',
    name: 'Teriyaki Chicken',
    category: 'Chicken',
    area: 'Japanese',
  );

  testWidgets('shows the name and "category · area"', (tester) async {
    await pumpCard(tester, full);

    expect(find.text('Teriyaki Chicken'), findsOneWidget);
    expect(find.text('Chicken · Japanese'), findsOneWidget);
  });

  testWidgets('a partial meal has no subtitle', (tester) async {
    await pumpCard(tester, const Meal(id: '1', name: 'Soup'));

    expect(find.textContaining('·'), findsNothing);
  });

  testWidgets('without a thumbnail it shows a placeholder icon', (
    tester,
  ) async {
    await pumpCard(tester, full);

    expect(find.byIcon(Icons.restaurant), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('the thumbnail is a Hero tagged with the meal id', (
    tester,
  ) async {
    await pumpCard(tester, full);

    expect(tester.widget<Hero>(find.byType(Hero)).tag, 'meal-52772');
  });

  testWidgets('tapping calls onTap', (tester) async {
    var taps = 0;
    await pumpCard(tester, full, onTap: () => taps++);

    await tester.tap(find.byType(MealCard));

    expect(taps, 1);
  });
}
