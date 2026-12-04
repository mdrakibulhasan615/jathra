---
id: T-028
title: m1-bulk-pick-again
status: DONE
milestone: MVP
complexity: normal
tdd: false
ui: true
designer_codes: false
external: []
depends_on: [T-025]
completed: 2026-12-04
fix_loops: 1
---

✅ DONE 2026-12-04

# T-028 m1-bulk-pick-again

## Goal
Developer request (2026-12-04): open the first-run quick pick page ("Which countries have you been to?") again, to mark many countries as Been in bulk.

## Acceptance criteria
- [x] Settings has a row "Add countries in bulk" (icon + label, 48 dp, glass style like the other rows) that opens the quick pick page as a pushed route.
- [x] Already marked countries show as they do now (existing marks are not changed). New ticks save as Been. Done saves and closes; Back or Skip closes without a save.
- [x] The first-run gate and the `quick_pick_done` flag behave as before.
- [x] Map, Stats and the share card show the new marks (they read the repo).
- [x] Widget test: the row opens the page; Done saves ticks and pops; Back saves nothing.

## Plan (Planner)
CEO plan (trivial, planner skipped): give `QuickPickScreen` a mode for the repeat use (no flag write, `Navigator.pop` on finish), or a callback the Settings caller passes. Add the Settings row in settings_tab_view.dart, reusing the existing row component. Reuse `applyQuickPick`.
## Design (Designer)
Spec only: reuse the existing Settings row component and the quick pick page as they are. Icon: a line "add list" style icon from the icon set the other rows use.
## Build notes (Builder)
Builder (2026-12-04): `openQuickPickAgain(context)` pushes a MaterialPageRoute (like SharePage); `QuickPickScreen.saveFlag` (false = no flag write); once-only `_close()`. Settings: `ListRow` "Add countries in bulk" (key `bulk-add`) in the Countries GlassCard under the territory switch; `onBulkAdd` with a double-tap guard in settings_tab.dart. `Ph.listPlus` added to glass_tokens.dart. New t028_bulk_pick_test.dart (Done, system Back, Skip double tap: old mark kept, ticks save only on Done, no flag write). onBulkAdd added in t020/t025 view and shot tests. analyze 0; 465 pass, 38 skip. Note: the page has no on-screen Back (system Back or Skip close it).
Fix loop 1 (Builder, 2026-12-04): pop only if `ModalRoute.of(ctx)?.isCurrent`; repeat mode labels Skip as "Cancel" (`skipLabel`); new test "Done, then system Back during the save: one pop, ticks saved". (CEO checked the code; agent report not delivered.)
## Test report (Tester)
Run 1 off-device (2026-12-04, after fix loop 1): PASS. analyze 0; 466 pass, 38 skip; new t028_shots_test.dart 4/4: `.shots/t28_{settings,settings_200,quick_pick_repeat,quick_pick_repeat_200}.png`. Row matches other rows; glyph 0xe2f8 = list with plus; "Cancel" label; old marks show as chips; 200% wraps, no overflow. Not tested: device look (phone in use by the developer).
Device run (2026-12-04): PASS. Row opens the page; existing mark shows (Ethiopia Wishlist); Cancel and system Back close without a save; no blank screen at 100%/200%. Done not tapped (real data). Shots `.shots/t28d_*-android.png`. Stats unchanged (10 of 197).
## Review verdict (Reviewer)
Review 1 (2026-12-04): NEEDS_FIXES.
- [Builder] quick_pick_screen.dart:36: Done, then system Back during the save; after the 300 ms exit `mounted` is still true and `pop()` pops the shell (blank screen). Fix: pop only if `ModalRoute.of(ctx)?.isCurrent ?? false`. Add a test: Done, then Back before the save ends.
- [Tester] no shot of the new Settings row or the pushed page (normal + 200%); glyph 0xe2f8 not checked visually. No phone.
Review 2 (2026-12-04): PASS. isCurrent guard at quick_pick_screen.dart:40, test :80 fails on old code; shots OK; first run keeps 'Skip'. analyze 0; 466 pass. Device look open.
- (Review 1) OK: applyQuickPick skips live marks (no downgrade), first-run gate unchanged, no flag write, double-tap guards, 48 dp, safeError, fixed snack text. Missing on-screen Back: not blocking; "Skip" label odd in repeat mode (later ticket).

## Developer sign-off
- [x] Approved on: 2026-12-04
