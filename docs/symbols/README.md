# Debug symbols

Symbols for 1.0.1+2, generated with `--split-debug-info`. Upload to Play
Console / Firebase Crashlytics for deobfuscation.

Built with:

```
flutter build apk --release --split-per-abi --obfuscate \
  --split-debug-info=build/symbols/1.0.1+2
```

| Version | ABI         | File                       |
|---------|-------------|----------------------------|
| 1.0.1+2 | armeabi-v7a | `app.android-arm.symbols`   |
| 1.0.1+2 | arm64-v8a   | `app.android-arm64.symbols` |
| 1.0.1+2 | x86_64      | `app.android-x64.symbols`   |

The `.symbols` files are not in git (`app.*.symbols` in `.gitignore`, about
8 MB per version). They are kept locally in `docs/symbols/<version>/` and
attached as `symbols-<version>.zip` to the GitHub Release of that version.

To read an obfuscated stack trace:

```
flutter symbolize -i stack.txt -d docs/symbols/1.0.1+2/app.android-arm64.symbols
```
