# Meal Planner

Flutter app for Lab 2 (Production-Ready REST API Client): TheMealDB catalogue + MockAPI.io meal plan collection.

Version **1.0.1+2** · applicationId `com.rauan.meal_planner` · solo, see [TEAM.md](TEAM.md).

## Screenshots

Release build 1.0.1+2 on an Android emulator.

| Catalogue | Collection |
|---|---|
| ![](docs/screenshots/catalogue.png) | ![](docs/screenshots/collection.png) |

## Run

```bash
flutter pub get
flutter run                          # prod env (default): real TheMealDB + MockAPI
flutter run --dart-define=ENV=dev    # dev env (same hosts today, see lib/core/env.dart)
flutter test                         # 357 tests, fakes only, no network
```

The environment is read in one place, `lib/core/env.dart` (R41); the About
screen shows version, mode, env and both hosts.

Sign-in is fake: any username and a password of at least the minimum length.

## Release build

```bash
flutter build apk --release --split-per-abi --obfuscate \
  --split-debug-info=build/symbols/1.0.1+2
```

- Signed with `android/meal-planner-release.jks` through `android/key.properties`
  (both gitignored, R40). Certificate fingerprint: [docs/keystore.txt](docs/keystore.txt).
- One APK per ABI: armeabi-v7a, arm64-v8a, x86_64. Each gets versionCode
  `1000 × ABI + 2`, so the About screen of the arm64 APK shows `1.0.1+2002`.
- Debug symbols per version: [docs/symbols/](docs/symbols/README.md).

## Architecture

```
lib/
  main.dart            composition root: Env → buildDependencies → providers (R19)
  core/
    api/               ApiClient (the only package:http user, R10), exceptions, timeout
    storage/           secure token storage
    ui/                shared ErrorView / loading / empty states
    env.dart           build environment (R41)
    dependencies.dart  buildDependencies: catalogue client has no token (R9)
  features/
    auth/ catalogue/ collection/ settings/ profile/ about/
```

Check the layering: `./tool/check_layers.sh` prints nothing when only
`core/api` and `*_repository.dart` import `package:http`.

## Docs

| File | What |
|---|---|
| [CHANGELOG.md](CHANGELOG.md) | versions and changes |
| [TEAM.md](TEAM.md) | owners, workflow, decisions with owner, contributions |
| [docs/packages.md](docs/packages.md) | every package: publisher, version, platforms, points, verdict (R33) |
| [docs/trace.md](docs/trace.md) | planted crash: trace, first own frame, path (R38) |
| [docs/keystore.txt](docs/keystore.txt) | release certificate (`keytool -list -v`) |
| [docs/symbols/](docs/symbols/README.md) | obfuscation symbols per version (R43) |

## Pre-release checklist (1.0.1+2)

- [x] 1. `flutter analyze`: 0 issues (R37)
- [x] 2. `dart format --set-exit-if-changed .`: no diff (R37)
- [x] 3. `flutter test`: 357 passed
- [x] 4. `./tool/check_layers.sh`: empty output (R10)
- [x] 5. Version bumped in pubspec.yaml: 1.0.0+1 → 1.0.1+2 (R39)
- [x] 6. applicationId is reverse-domain: `com.rauan.meal_planner` (R39)
- [x] 7. `String.fromEnvironment` only in `lib/core/env.dart`; About shows version, mode, env, hosts (R41)
- [x] 8. `key.properties` and `*.jks` gitignored, not in git history (R40)
- [x] 9. Release APK signed with the own key; SHA-256 equals `docs/keystore.txt` (R40)
- [x] 10. Built with `--split-per-abi --obfuscate --split-debug-info` (R43)
- [x] 11. Symbols for 1.0.1+2 archived (R43)
- [x] 12. Adaptive icon, Android 12 splash, label "Meal Planner", INTERNET permission, iOS display name (R42)
- [x] 13. Release APK installed on a device; sign-in, catalogue, collection, settings, About checked (R43)
- [x] 14. CHANGELOG, TEAM, packages, trace and README updated for this version (R44, R45)
- [x]  Two GitHub Releases (v1.0.0 source-only, v1.0.1 with arm64 APK attached) — published 2026-12-09
