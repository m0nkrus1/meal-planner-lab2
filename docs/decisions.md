# Decisions

| Decision | Owner | Rejected alternative |
|---|---|---|
| TheMealDB + MockAPI.io instead of REST Countries + trips | Rauan | REST Countries: flat nesting, weaker R13 test |
| Fake auth instead of a real /auth/login | Rauan | Real login: no backend endpoint on MockAPI, slower defence |
| Catalogue ApiClient built without SecureStore | Rauan | With SecureStore: token leaks to a third-party host (R9) |
| Timeout 10s in one place, ApiClient.defaultTimeout | Rauan | Per-repository timeouts: scattered, harder to defend (task #3) |
| ModelParseException carries resource.field | Rauan | Rethrow raw TypeError: no JSON key in the message (R15) |
| buildDependencies in main.dart | Rauan | in core/dependencies.dart (R19 violation) |
| Provider (watch in build, read in callbacks, select on CollectionBadge) | Rauan | ListenableBuilder: no select, weak R18 answer |
| Settings read before runApp | Rauan | After runApp: light-theme flash before dark (R20) |
| Cache only on NoConnectionException | Rauan | Cache on all errors: hides 500/404, dishonest (R30) |
| Photo copied to documents, path in SharedPreferences | Rauan | Photo in prefs as base64: slow, size limit (R32) |
| MockAPI resource /meat-plans (with 'a'), empty basePath | Rauan | /meal-plans: 404 on the real backend |
| Form save catches Object and shows a SnackBar | Rauan | Only ApiException: spinner hangs on other errors (PR #10) |
| String.fromEnvironment only in lib/core/env.dart | Rauan | Reading defines across files: hosts not in one place (R41) |
| Release APK with --split-per-abi --obfuscate, symbols archived | Rauan | One fat APK without obfuscation: bigger, unreadable traces lost (R43) |
| USE_FAKES switches repositories in buildDependencies | Rauan | Fakes in main.dart with if: composition logic in two places |
| Чекбокс на карточке, апдейт через репозиторий с SnackBar на ошибку | Rauan | notifier.update: при ошибке весь список превращается в ErrorView, пользователь теряет экран |
