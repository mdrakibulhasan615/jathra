# Nightly cleanup 2026-12-04

Base: master c4c9a4c. Branch: `nightly/cleanup-2026-12-04`.

## Counts
- Baseline: `flutter analyze` 0 issues. `flutter test` 473 passed, 43 skipped, 0 failed.
- Final: `flutter analyze` 0 issues. `flutter test` 473 passed, 43 skipped, 0 failed.

## Fixes applied
1. `test/app/app_ui_test.dart`: delete the local `app()` copy. Import `app` from `helpers.dart` (same body).
2. `test/app/map/country_layer_test.dart`: remove a leftover debug `print` of the asset size. No assertion changed.

## Checked, no slop found
- All logs use `safeError` (one exception below). No commented-out code. No stale TODOs.
- No test imports another `*_test.dart` file. No unused top-level symbols in `lib/`.

## Needs the developer
1. `lib/design/glass/glass.dart:57` logs `${e.runtimeType}`, not `safeError(e)`. The output is the same. A fix makes `lib/design` import `lib/app/safe_error.dart`. Decide: move `safe_error.dart` to a shared folder, or keep it as is.
2. `small()` in `test/app/app_ui_test.dart` differs from `small()` in `test/app/helpers.dart` (helpers also turns off animations). Merging them changes test conditions.
3. `waitFor()` in `test/app/t021_logic_test.dart` and `test/app/t028_bulk_pick_test.dart` differ (fake-time pump, `gone` flag). Merging them changes test timing.

## How to take the fixes
- Review: `git -C C:\Users\User\Desktop\Claude_Projects\Been diff master...nightly/cleanup-2026-12-04`
- Accept (on master): `git merge nightly/cleanup-2026-12-04`
- Drop: `git worktree remove ..\Been-nightly-2026-12-04` then `git branch -D nightly/cleanup-2026-12-04`

No earlier nightly branches exist, so nothing was deleted.
