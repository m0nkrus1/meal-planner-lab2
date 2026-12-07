import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/api/api_exception.dart';
import 'package:meal_planner/core/ui/state_views.dart';

Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  group('LoadingView', () {
    testWidgets('shows a progress indicator', (tester) async {
      await tester.pumpWidget(wrap(const LoadingView()));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });

  group('ErrorView', () {
    testWidgets('Retry calls the callback once', (tester) async {
      var retries = 0;
      await tester.pumpWidget(
        wrap(
          ErrorView(const NoConnectionException(), onRetry: () => retries++),
        ),
      );

      await tester.tap(find.text('Retry'));

      expect(retries, 1);
    });

    final cases = <(ApiException, String)>[
      (const NoConnectionException(), 'Нет соединения'),
      (const UnauthorizedException(), 'войти снова'),
      (const NotFoundException(), 'Ничего не найдено'),
      (const ClientErrorException(422), '422'),
      (const ServerException(503), '503'),
      (const BadResponseException('x'), 'неожиданный ответ'),
    ];
    for (final (error, fragment) in cases) {
      testWidgets('has its own message for ${error.runtimeType}', (
        tester,
      ) async {
        await tester.pumpWidget(wrap(ErrorView(error, onRetry: () {})));

        expect(find.textContaining(fragment), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);
      });
    }
  });

  group('EmptyView', () {
    testWidgets('shows the message and no button without an action', (
      tester,
    ) async {
      await tester.pumpWidget(wrap(const EmptyView('Пусто')));

      expect(find.text('Пусто'), findsOneWidget);
      expect(find.byType(OutlinedButton), findsNothing);
    });

    testWidgets('the action button calls the callback', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        wrap(
          EmptyView('Пусто', actionLabel: 'Очистить', onAction: () => taps++),
        ),
      );

      await tester.tap(find.text('Очистить'));

      expect(taps, 1);
    });

    testWidgets('a label without a callback shows no button', (tester) async {
      await tester.pumpWidget(wrap(const EmptyView('Пусто', actionLabel: 'X')));

      expect(find.byType(OutlinedButton), findsNothing);
    });
  });
}
