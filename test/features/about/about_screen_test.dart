import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/env.dart';
import 'package:meal_planner/features/about/about_screen.dart';
import 'package:package_info_plus/package_info_plus.dart';

PackageInfo fakeInfo() => PackageInfo(
  appName: 'Meal Planner',
  packageName: 'com.rauan.meal_planner',
  version: '1.0.1',
  buildNumber: '2',
);

const testEnv = Env(
  name: 'test',
  mealDbHost: 'meals.example.com',
  mockApiHost: 'plans.example.com',
);

Future<void> pumpAbout(WidgetTester tester, {Env? env}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: AboutScreen(env: env, packageInfo: fakeInfo()),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('AboutScreen (R41)', () {
    testWidgets('shows the version, mode, environment and both hosts', (
      tester,
    ) async {
      await pumpAbout(tester, env: testEnv);

      expect(find.text('О приложении'), findsOneWidget);
      expect(find.text('1.0.1+2'), findsOneWidget);
      expect(find.text('debug'), findsOneWidget); // tests are not release
      expect(find.text('test'), findsOneWidget);
      expect(find.text('meals.example.com'), findsOneWidget);
      expect(find.text('plans.example.com'), findsOneWidget);
    });

    testWidgets('without an env it shows the build env (prod)', (tester) async {
      await pumpAbout(tester);

      expect(find.text(Env.prod.name), findsOneWidget);
      expect(find.text(Env.prod.mealDbHost), findsOneWidget);
      expect(find.text(Env.prod.mockApiHost), findsOneWidget);
    });

    testWidgets('without fakes the data source is the network', (tester) async {
      await pumpAbout(tester, env: testEnv);

      expect(find.text('сеть'), findsOneWidget);
    });

    testWidgets('with USE_FAKES it says the data is fake (F11)', (
      tester,
    ) async {
      await pumpAbout(tester, env: testEnv.withFakes(true));

      expect(find.text('фейки (USE_FAKES, без сети)'), findsOneWidget);
      expect(find.text('test'), findsOneWidget); // env name is kept
    });

    testWidgets('Лицензии opens the licence page', (tester) async {
      await pumpAbout(tester, env: testEnv);

      await tester.tap(find.text('Лицензии'));
      await tester.pumpAndSettle();

      expect(find.byType(LicensePage), findsOneWidget);
    });
  });
}
