# Packages (R33)

Every package in `pubspec.yaml`, checked on pub.dev on 2026-12-09.
"Locked" is the version in `pubspec.lock`; "Latest" is the newest on pub.dev.
Points are pub points (out of 160). Dependencies are the package's direct runtime dependencies.

## Runtime

### http
- **Publisher:** dart.dev
- **Locked / Latest:** 1.6.0 / 1.6.0 (2025-11-10)
- **Platforms:** Android, iOS, Web, macOS, Linux, Windows
- **Points:** 160/160
- **Dependencies:** async, http_parser, meta, web
- **Verdict:** necessary, maintained, minimal; used only in core/api (R10, `tool/check_layers.sh`).

### provider
- **Publisher:** dash-overflow.net
- **Locked / Latest:** 6.1.5+1 / 6.1.5+1 (2025-08-19)
- **Platforms:** Android, iOS, Web, macOS, Linux, Windows
- **Points:** 150/160
- **Dependencies:** collection, nested
- **Verdict:** necessary (R17, R18), the state-management package Flutter docs recommend; stable, small.

### url_launcher
- **Publisher:** flutter.dev
- **Locked / Latest:** 6.3.3 / 6.3.3 (2026-10-02)
- **Platforms:** Android, iOS, Web, macOS, Linux, Windows
- **Points:** 160/160
- **Dependencies:** url_launcher_platform_interface + one implementation per platform
- **Verdict:** necessary for the source/YouTube links on the detail screen; first-party, maintained.

### flutter_secure_storage
- **Publisher:** steenbakker.dev
- **Locked / Latest:** 11.2.0 / 11.2.0 (2026-09-16)
- **Platforms:** Android, iOS, Web, macOS, Linux, Windows
- **Points:** 160/160
- **Dependencies:** meta, flutter_secure_storage_platform_interface + one implementation per platform
- **Verdict:** necessary for the token (R29: Keystore / Keychain, not SharedPreferences); verified publisher, actively maintained.

### shared_preferences
- **Publisher:** flutter.dev
- **Locked / Latest:** 2.5.6 / 2.5.6 (2026-10-05)
- **Platforms:** Android, iOS, Web, macOS, Linux, Windows
- **Points:** 160/160
- **Dependencies:** shared_preferences_platform_interface + one implementation per platform
- **Verdict:** necessary for settings and the photo path (R20, R32); first-party, never used for secrets.

### path_provider
- **Publisher:** flutter.dev
- **Locked / Latest:** 2.1.6 / 2.1.6 (2026-06-15)
- **Platforms:** Android, iOS, macOS, Linux, Windows (no Web)
- **Points:** 160/160
- **Dependencies:** path_provider_platform_interface + one implementation per platform
- **Verdict:** necessary for the documents directory (catalogue cache R30, photo R32); first-party. No Web is fine: the app targets mobile.

### image_picker
- **Publisher:** flutter.dev
- **Locked / Latest:** 1.2.4 / 1.2.4 (2026-10-06)
- **Platforms:** Android, iOS, Web, macOS, Linux, Windows
- **Points:** 160/160
- **Dependencies:** image_picker_platform_interface + one implementation per platform
- **Verdict:** necessary for the profile photo (R31); first-party, maintained.

### permission_handler
- **Publisher:** baseflow.com
- **Locked / Latest:** 13.1.1 / 13.1.1 (2026-12-07)
- **Platforms:** Android, iOS, Web, Windows
- **Points:** 160/160
- **Dependencies:** meta, permission_handler_platform_interface + Android, Apple, HTML, Windows implementations
- **Verdict:** necessary for the photo permission flow incl. "permanently denied → settings" (R31); verified publisher, very recent release. Cost: forced compileSdk 37.

### package_info_plus
- **Publisher:** fluttercommunity.dev
- **Locked / Latest:** 10.2.2 / 10.2.2 (2026-10-01)
- **Platforms:** Android, iOS, Web, macOS, Linux, Windows
- **Points:** 150/160
- **Dependencies:** clock, ffi, flutter_web_plugins, http, meta, path, web, win32, package_info_plus_platform_interface
- **Verdict:** necessary for the version on the About screen (R41); Flutter Community, maintained. Heaviest dependency list here, but all well-known packages.

### cupertino_icons
- **Publisher:** flutter.dev
- **Locked / Latest:** 1.0.9 / 2.0.0 (2026-09-29)
- **Platforms:** Android, iOS, Web, macOS, Linux, Windows
- **Points:** 160/160
- **Dependencies:** none
- **Verdict:** **not used** (no `CupertinoIcons` in lib/); left from `flutter create`. Candidate for removal; icons are tree-shaken, so it does not grow the APK.

## Dev only (not in the APK)

### flutter_launcher_icons
- **Publisher:** fluttercommunity.dev
- **Locked / Latest:** 0.14.4 / 0.14.4 (2025-06-10)
- **Platforms:** Android, iOS, macOS, Linux, Windows
- **Points:** 150/160
- **Dependencies:** args, checked_yaml, cli_util, image, json_annotation, path, yaml
- **Verdict:** useful generator for the adaptive icon (R42); run once, nothing at runtime. Known bug: it rewrites `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS` in project.pbxproj; revert that line after running.

### flutter_native_splash
- **Publisher:** jonhanson.net
- **Locked / Latest:** 2.4.8 / 2.4.8 (2026-05-29)
- **Platforms:** Android, iOS, Web
- **Points:** 160/160
- **Dependencies:** ansicolor, args, flutter_web_plugins, html, image, meta, path, universal_io, xml, yaml
- **Verdict:** useful generator for the Android 12 splash (R42); run once, nothing at runtime.

### flutter_lints
- **Publisher:** flutter.dev
- **Locked / Latest:** 6.0.0 / 6.0.0 (2025-05-27)
- **Platforms:** all (analysis only)
- **Points:** 160/160
- **Dependencies:** lints
- **Verdict:** necessary for R37 (`flutter analyze` 0 issues); first-party.

### path_provider_platform_interface
- **Publisher:** flutter.dev
- **Locked / Latest:** 2.1.3 / 2.1.3 (2026-06-15)
- **Platforms:** all
- **Points:** 140/160
- **Dependencies:** platform, plugin_platform_interface
- **Verdict:** test only: `FakePathProvider` replaces the documents directory in cache and photo tests.

### plugin_platform_interface
- **Publisher:** flutter.dev
- **Locked / Latest:** 2.1.8 / 2.1.8 (2024-01-04)
- **Platforms:** all
- **Points:** 150/160
- **Dependencies:** meta
- **Verdict:** test only: `MockPlatformInterfaceMixin` lets `FakePathProvider` register itself. Old release date, but it is a tiny, stable interface.
