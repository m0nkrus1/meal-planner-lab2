import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/material.dart';
import 'package:meal_planner/core/env.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Version, build mode, environment and hosts (R41), plus the licences.
/// Opened from the AppShell AppBar with push (R28).
///
/// [env] and [packageInfo] can be handed in by tests; in the app [env] comes
/// from the build and [packageInfo] from the platform.
class AboutScreen extends StatefulWidget {
  const AboutScreen({this.env, this.packageInfo, super.key});

  final Env? env;
  final PackageInfo? packageInfo;

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  /// Created once, not in build: a rebuild must not ask the platform again.
  late final Future<PackageInfo> _info = widget.packageInfo != null
      ? Future.value(widget.packageInfo)
      : PackageInfo.fromPlatform();

  late final Env _env = widget.env ?? Env.fromEnvironment();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('О приложении')),
      body: FutureBuilder<PackageInfo>(
        future: _info,
        builder: (context, snapshot) {
          final info = snapshot.data;
          final version = info != null
              ? '${info.version}+${info.buildNumber}'
              : snapshot.hasError
              ? 'неизвестна'
              : '…';
          return ListView(
            children: [
              ListTile(
                leading: const Icon(Icons.tag),
                title: const Text('Версия'),
                subtitle: Text(version),
              ),
              const ListTile(
                leading: Icon(Icons.build_outlined),
                title: Text('Режим'),
                subtitle: Text(kReleaseMode ? 'release' : 'debug'),
              ),
              ListTile(
                leading: const Icon(Icons.layers_outlined),
                title: const Text('Окружение'),
                subtitle: Text(_env.name),
              ),
              ListTile(
                leading: const Icon(Icons.storage_outlined),
                title: const Text('Данные'),
                subtitle: Text(
                  _env.useFakes ? 'фейки (USE_FAKES, без сети)' : 'сеть',
                ),
              ),
              ListTile(
                leading: const Icon(Icons.restaurant_menu),
                title: const Text('Хост каталога'),
                subtitle: Text(_env.mealDbHost),
              ),
              ListTile(
                leading: const Icon(Icons.cloud_outlined),
                title: const Text('Хост коллекции'),
                subtitle: Text(_env.mockApiHost),
              ),
              ListTile(
                leading: const Icon(Icons.description_outlined),
                title: const Text('Лицензии'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'Meal Planner',
                  applicationVersion: info?.version,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
