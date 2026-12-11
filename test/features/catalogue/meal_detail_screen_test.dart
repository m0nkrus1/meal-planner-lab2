import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
Future<void> pumpDetail(
  WidgetTester tester,
  Meal meal, {
  VoidCallback? onAddToPlan,
}) async {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: MealDetailScreen(
        meal: meal,
        launchUrl: fakeLaunch,
        onAddToPlan: onAddToPlan,
      ),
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

  group('add to plan', () {
    testWidgets('without onAddToPlan there is no button', (tester) async {
      await pumpDetail(tester, full);

      expect(find.text('Добавить в план'), findsNothing);
    });

    testWidgets('the button calls onAddToPlan', (tester) async {
      var calls = 0;
      await pumpDetail(tester, full, onAddToPlan: () => calls++);

      await tester.tap(find.text('Добавить в план'));

      expect(calls, 1);
    });
  });

  group('ingredient checkboxes', () {
    testWidgets('one unchecked checkbox per ingredient', (tester) async {
      await pumpDetail(tester, full);

      final boxes = tester.widgetList<CheckboxListTile>(
        find.byType(CheckboxListTile),
      );
      expect(boxes, hasLength(3));
      expect(boxes.map((b) => b.value), everyElement(isFalse));
    });

    testWidgets('tapping a row ticks it and strikes it through, again '
        'unticks it', (tester) async {
      await pumpDetail(tester, full);

      await tester.tap(find.text('water'));
      await tester.pump();

      CheckboxListTile row() => tester.widget<CheckboxListTile>(
        find.widgetWithText(CheckboxListTile, 'water'),
      );
      expect(row().value, isTrue);
      expect(
        tester.widget<Text>(find.text('water')).style?.decoration,
        TextDecoration.lineThrough,
      );

      await tester.tap(find.text('water'));
      await tester.pump();
      expect(row().value, isFalse);
    });

    testWidgets('no ingredients: no copy button', (tester) async {
      await pumpDetail(tester, const Meal(id: '1', name: 'Soup'));

      expect(find.byType(CheckboxListTile), findsNothing);
      expect(find.text('Скопировать список покупок'), findsNothing);
    });
  });

  group('shopping list', () {
    /// Captures what goes to the clipboard instead of the platform.
    List<String> mockClipboard(WidgetTester tester) {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            final args = call.arguments as Map<Object?, Object?>;
            copied.add(args['text']! as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      return copied;
    }

    testWidgets('copies every ingredient when nothing is ticked', (
      tester,
    ) async {
      final copied = mockClipboard(tester);
      await pumpDetail(tester, full);

      await tester.tap(find.text('Скопировать список покупок'));
      await showSnackBar(tester);

      expect(
        copied.single,
        [
          'Teriyaki Chicken',
          '• soy sauce — 3/4 cup',
          '• water — 1/2 cup',
          '• salt',
        ].join('\n'),
      );
      expect(find.text('Список покупок скопирован (3)'), findsOneWidget);
    });

    testWidgets('ticked ingredients are left out', (tester) async {
      final copied = mockClipboard(tester);
      await pumpDetail(tester, full);

      await tester.tap(find.text('soy sauce'));
      await tester.pump();
      await tester.tap(find.text('Скопировать список покупок'));
      await showSnackBar(tester);

      expect(copied.single, isNot(contains('soy sauce')));
      expect(copied.single, contains('• water — 1/2 cup'));
      expect(find.text('Список покупок скопирован (2)'), findsOneWidget);
    });

    testWidgets('everything ticked: nothing copied, the user is told', (
      tester,
    ) async {
      final copied = mockClipboard(tester);
      await pumpDetail(tester, full);

      for (final name in ['soy sauce', 'water', 'salt']) {
        await tester.tap(find.text(name));
        await tester.pump();
      }
      await tester.tap(find.text('Скопировать список покупок'));
      await showSnackBar(tester);

      expect(copied, isEmpty);
      expect(find.text('Всё уже есть, список пуст'), findsOneWidget);
    });
  });
}
