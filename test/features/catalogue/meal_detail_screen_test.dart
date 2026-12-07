import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/features/catalogue/ingredient.dart';
import 'package:meal_planner/features/catalogue/meal.dart';
import 'package:meal_planner/features/catalogue/meal_detail_screen.dart';
import 'package:url_launcher/url_launcher.dart' show LaunchMode;

const youtubeUrl = 'https://www.youtube.com/watch?v=4aZr5hZXP_s';
const sourceUrl = 'https://example.com/recipe';

const full = Meal(
  id: '52772',
  name: 'Teriyaki Chicken',
  category: 'Chicken',
  area: 'Japanese',
  instructions: 'Preheat oven to 350 F.',
  youtube: youtubeUrl,
  source: sourceUrl,
  ingredients: [
    Ingredient(name: 'soy sauce', measure: '3/4 cup'),
    Ingredient(name: 'water', measure: '1/2 cup'),
    Ingredient(name: 'salt'),
  ],
);

/// Records every launch instead of calling the platform.
final launches = <(Uri, LaunchMode)>[];
var launchResult = true;

Future<bool> fakeLaunch(
  Uri uri, {
  LaunchMode mode = LaunchMode.platformDefault,
}) async {
  launches.add((uri, mode));
  return launchResult;
}

/// A tall window, so every button is on screen and can be tapped.
Future<void> pumpDetail(WidgetTester tester, Meal meal) async {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: MealDetailScreen(meal: meal, launchUrl: fakeLaunch),
    ),
  );
}

/// Lets a SnackBar slide in (its auto-dismiss timer is 4 s, so it is still up).
Future<void> showSnackBar(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 750));
}

void main() {
  setUp(() {
    launches.clear();
    launchResult = true;
  });

  group('content', () {
    testWidgets('shows the name, category, area and instructions', (
      tester,
    ) async {
      await pumpDetail(tester, full);

      // Once in the AppBar title and once as the heading.
      expect(find.text('Teriyaki Chicken'), findsNWidgets(2));
      expect(find.text('Chicken · Japanese'), findsOneWidget);
      expect(find.text('Preheat oven to 350 F.'), findsOneWidget);
    });

    testWidgets('renders every nested ingredient with its measure (R13)', (
      tester,
    ) async {
      await pumpDetail(tester, full);

      expect(find.text('Ингредиенты'), findsOneWidget);
      expect(find.byType(ListTile), findsNWidgets(3));
      expect(find.text('soy sauce'), findsOneWidget);
      expect(find.text('3/4 cup'), findsOneWidget);
      expect(find.text('water'), findsOneWidget);
      expect(find.text('1/2 cup'), findsOneWidget);
      expect(find.text('salt'), findsOneWidget);
    });

    testWidgets('a meal without ingredients has no ingredients section', (
      tester,
    ) async {
      await pumpDetail(tester, const Meal(id: '1', name: 'Soup'));

      expect(find.text('Ингредиенты'), findsNothing);
      expect(find.byType(ListTile), findsNothing);
    });

    testWidgets('missing instructions show a placeholder sentence', (
      tester,
    ) async {
      await pumpDetail(tester, const Meal(id: '1', name: 'Soup'));

      expect(find.text('Инструкции недоступны'), findsOneWidget);
    });
  });

  group('link buttons', () {
    testWidgets('no youtube link means no video button', (tester) async {
      await pumpDetail(tester, full.copyWith(youtube: () => null));

      expect(find.text('Смотреть видео'), findsNothing);
      expect(find.text('Источник'), findsOneWidget);
    });

    testWidgets('no source link means no source button', (tester) async {
      await pumpDetail(tester, full.copyWith(source: () => null));

      expect(find.text('Источник'), findsNothing);
      expect(find.text('Смотреть видео'), findsOneWidget);
    });

    testWidgets('both links present: both buttons shown', (tester) async {
      await pumpDetail(tester, full);

      expect(find.text('Смотреть видео'), findsOneWidget);
      expect(find.text('Источник'), findsOneWidget);
    });

    testWidgets('the video button opens the youtube Uri externally', (
      tester,
    ) async {
      await pumpDetail(tester, full);

      await tester.tap(find.text('Смотреть видео'));
      await tester.pump();

      expect(launches, hasLength(1));
      expect(launches.single.$1, Uri.parse(youtubeUrl));
      expect(launches.single.$2, LaunchMode.externalApplication);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('the source button opens the source Uri externally', (
      tester,
    ) async {
      await pumpDetail(tester, full);

      await tester.tap(find.text('Источник'));
      await tester.pump();

      expect(launches.single.$1, Uri.parse(sourceUrl));
      expect(launches.single.$2, LaunchMode.externalApplication);
    });

    testWidgets('launchUrl returning false shows a message (R27)', (
      tester,
    ) async {
      launchResult = false;
      await pumpDetail(tester, full);

      await tester.tap(find.text('Смотреть видео'));
      await showSnackBar(tester);

      expect(find.text('Не удалось открыть ссылку'), findsOneWidget);
    });

    testWidgets('a link that does not parse shows the message and never '
        'reaches the launcher', (tester) async {
      await pumpDetail(tester, full.copyWith(source: () => 'http://[::1'));

      await tester.tap(find.text('Источник'));
      await showSnackBar(tester);

      expect(launches, isEmpty);
      expect(find.text('Не удалось открыть ссылку'), findsOneWidget);
    });
  });

  testWidgets('"Добавить в коллекцию" says it is coming soon', (tester) async {
    await pumpDetail(tester, full);

    await tester.tap(find.text('Добавить в коллекцию'));
    await showSnackBar(tester);

    expect(find.text('Скоро: добавление в коллекцию'), findsOneWidget);
  });
}
