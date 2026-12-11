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
      // Holds with and without --dart-define=USE_FAKES=true.
      expect(Env.fromEnvironment().name, 'prod');
      expect(Env.fromEnvironment().mealDbHost, Env.prod.mealDbHost);
    });
  });

  group('Env.useFakes (F11)', () {
    test('off by default', () {
      expect(Env.prod.useFakes, isFalse);
      expect(Env.dev.useFakes, isFalse);
      expect(Env.resolve(name: 'prod', useFakes: false), same(Env.prod));
      expect(Env.resolve(name: 'dev', useFakes: false), same(Env.dev));
    });

    test('USE_FAKES=true keeps the env name and hosts, turns fakes on', () {
      final env = Env.resolve(name: 'dev', useFakes: true);

      expect(env.useFakes, isTrue);
      expect(env.name, 'dev');
      expect(env.mealDbHost, Env.dev.mealDbHost);
      expect(env.mockApiHost, Env.dev.mockApiHost);
    });

    test('an unknown ENV falls back to prod, fakes or not', () {
      expect(Env.resolve(name: 'staging', useFakes: true).name, 'prod');
    });
  });
}
