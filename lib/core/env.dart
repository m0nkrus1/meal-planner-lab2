/// The build environment (R41). The only file that reads
/// `String.fromEnvironment`: everything else gets an [Env].
///
/// Pick one with `--dart-define=ENV=dev`; without it the build is prod.
/// `--dart-define=USE_FAKES=true` swaps both repositories for the offline
/// fakes (F11): the app then runs with no network at all.
class Env {
  const Env({
    required this.name,
    required this.mealDbHost,
    required this.mockApiHost,
    this.useFakes = false,
  });

  final String name;

  /// True: deterministic in-memory repositories, no HTTP requests (F11).
  final bool useFakes;

  /// TheMealDB: the read-only catalogue.
  final String mealDbHost;

  /// MockAPI: the user's collection of meal plans.
  final String mockApiHost;

  static const prod = Env(
    name: 'prod',
    mealDbHost: 'www.themealdb.com',
    mockApiHost: '6b16806e4dc1db2e1e177ff2.mockapi.io',
  );

  static const dev = Env(
    name: 'dev',
    mealDbHost: 'www.themealdb.com',
    mockApiHost: '6b16806e4dc1db2e1e177ff2.mockapi.io',
  );

  /// The same env with [useFakes] set.
  Env withFakes(bool useFakes) => Env(
    name: name,
    mealDbHost: mealDbHost,
    mockApiHost: mockApiHost,
    useFakes: useFakes,
  );

  /// Pure, so tests can check every combination without a --dart-define.
  static Env resolve({required String name, required bool useFakes}) {
    final base = name == 'dev' ? dev : prod;
    return useFakes ? base.withFakes(true) : base;
  }

  static Env fromEnvironment() => resolve(
    name: const String.fromEnvironment('ENV', defaultValue: 'prod'),
    useFakes: const bool.fromEnvironment('USE_FAKES'),
  );
}
