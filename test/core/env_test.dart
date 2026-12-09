import 'package:flutter_test/flutter_test.dart';
import 'package:meal_planner/core/env.dart';

void main() {
  group('Env (R41)', () {
    test('prod has the real hosts', () {
      expect(Env.prod.name, 'prod');
      expect(Env.prod.mealDbHost, 'www.themealdb.com');
      expect(Env.prod.mockApiHost, '6b16806e4dc1db2e1e177ff2.mockapi.io');
    });

    test('dev has its name and both hosts', () {
      expect(Env.dev.name, 'dev');
      expect(Env.dev.mealDbHost, 'www.themealdb.com');
      expect(Env.dev.mockApiHost, '6b16806e4dc1db2e1e177ff2.mockapi.io');
    });

    test('without --dart-define=ENV the build is prod', () {
      expect(Env.fromEnvironment(), same(Env.prod));
    });
  });
}
