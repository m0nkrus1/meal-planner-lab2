# Changelog

All notable changes to this project. Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Added
- Mark a plan as cooked: a checkbox on the collection card (strikes the title,
  status chip «Готово»); disabled while the request is in flight, a failure
  shows a SnackBar and keeps the list

## [1.0.1+2] - 2026-12-09

### Released
- 2026-12-09: git tag `v1.0.1`, GitHub Release with the signed split-per-abi APKs
  (armeabi-v7a, arm64-v8a, x86_64) and `symbols-1.0.1+2.zip`

### Added
- Profile photo (image_picker + permission_handler)
- Offline catalogue cache (documents directory, isStale banner)
- Settings (shared_preferences, dark theme, default filter)
- Auth gate (fake sign-in, secure token storage)
- About screen (Env, version, hosts)
- Adaptive icon, Android 12 splash

### Fixed
- Form save no longer hangs on non-ApiException
- MockAPI schema: id field, correct types (notes string, rating number)

## [1.0.0+1] - 2026-12-09

### Added
- First release: catalogue, detail, collection CRUD, form, auth, settings, cache, profile photo
