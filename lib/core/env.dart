/// The build environment (R41). The only file that reads
/// `String.fromEnvironment`: everything else gets an [Env].
///
/// Pick one with `--dart-define=ENV=dev`; without it the build is prod.
class Env {
  const Env({
    required this.name,
    required this.mealDbHost,
    required this.mockApiHost,
  });

  final String name;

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

  static Env fromEnvironment() {
    const name = String.fromEnvironment('ENV', defaultValue: 'prod');
    return name == 'dev' ? dev : prod;
  }
}
