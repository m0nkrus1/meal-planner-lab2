# Planted crash trace (R38)

## Symptom

Saving an edited plan whose `id` is `null` (for example a MockAPI response
without `"id"`) throws a programming error in the repository:

```
Invalid argument(s): Cannot update a plan without an id
#0      HttpMealPlanRepository.update (package:meal_planner/features/collection/http_meal_plan_repository.dart:53:7)
#1      main.<anonymous closure> (file:///…/test/zz_trace_tmp_test.dart:15:18)
#2      Declarer.test.<anonymous closure>.<anonymous closure> (package:test_api/src/backend/declarer.dart:253:25)
<asynchronous suspension>
#3      Declarer.test.<anonymous closure> (package:test_api/src/backend/declarer.dart:250:11)
<asynchronous suspension>
#4      Invoker._waitForOutstandingCallbacks.<anonymous closure> (package:test_api/src/backend/invoker.dart:318:9)
<asynchronous suspension>
```

Captured on 2026-12-09 by calling `HttpMealPlanRepository.update` with
`id: null` from a throw-away test (frame #1). From the app the caller is
`_MealPlanFormScreenState._save` instead.

## First own frame

`lib/features/collection/http_meal_plan_repository.dart:53` (column 7), the
`throw ArgumentError(...)` in `HttpMealPlanRepository.update`.

## Path

1. `main()` (`lib/main.dart`) → `buildDependencies` → `HttpMealPlanRepository(collectionApi)`
2. `MealPlannerApp` → `AuthGate` → `AppShell` → tab "Коллекция" → `CollectionListScreen`
3. Tap a plan → `MealPlanFormScreen(initialPlan: plan, repository: …)`
4. "Сохранить" → `_MealPlanFormScreenState._save()`
   (`lib/features/collection/meal_plan_form_screen.dart:63`)
5. `initialPlan != null` → `widget.repository.update(plan)` (line 88)
6. `HttpMealPlanRepository.update` → `plan.id == null` → **throw** (line 53)

## Before and after the fix

- **Before** (`4ed3ffd`, the commit before the fix): `_save` caught only `ApiException`, so the
  `ArgumentError` escaped, `_saving` stayed `true` and the Save button spun
  forever.
- **After** (`b636190`, PR #10): `on Object catch` logs it with `debugPrint`,
  shows "Не удалось сохранить план…" and re-enables Save. Covered by
  `test/features/collection/meal_plan_form_screen_test.dart` ("a non-API error
  (update of a plan without an id) …").

## How to reproduce

1. `flutter test test/features/collection/http_meal_plan_repository_test.dart --name "without an id"`:
   the repository throws `ArgumentError` (the test expects it).
2. In the app: on MockAPI, remove the `id` field of one `meat-plans` item (or
   rename the field in the schema), pull to refresh the collection, open the
   plan and tap "Сохранить": the SnackBar appears and the console shows
   `save failed: Invalid argument(s): Cannot update a plan without an id`.
3. In a release build the stack is obfuscated; read it with
   `flutter symbolize -i stack.txt -d docs/symbols/1.0.1+2/app.android-arm64.symbols`.
