---
id: T-025
title: m1-screens-restyle
status: DONE
milestone: MVP
complexity: normal
tdd: false
ui: true
designer_codes: true
external: []
depends_on: [T-023]
completed: 2026-12-04
fix_loops: 3
---

✅ DONE 2026-12-04

# T-025 m1-screens-restyle

## Goal
Restyle every other screen to the glass system (SPEC.md, D-006). No new features.
- Country sheet (glass sheet, status chips with icons).
- Search page.
- Stats tab: large thin numerals with dimmed tail ("12 of 197", "6.1%", "3 of 6"), small labels, glass cards with staggered entry; "Share my map" button.
- Settings tab: remove the theme row; territory toggle, credits, licences, delete all (dialog with Cancel first).
- Quick pick, back-up banner, credits sheet, all dialogs and snack messages.
- Update the shot tests (`.shots/t25_*.png`) and replace the old T-020/T-021 shots that show the light style.
- Does not touch the map files of T-024 (runs in parallel).
- Deferred from T-023 (2026-12-04):
  - Each small-country dot fades at its own `readableZoom(w)`, not the fixed class end (`MapFill.dotFadeEnd`, `dotOpacityExpression`), so Monaco/Vatican/San Marino keep a dot to about z9.
  - A tap target on the small-country dot (globe tap on the dot opens nothing today).
  - MapLibre flat map attribution (none shown today).
  - Hatch: small bright joins at tile edges.
  - Stats text readability over map labels.
  - Restyle BackupBanner (still old padding and look).

## Plan (Planner, 2026-12-04)
**CEO decision (developer away, told the CEO to decide):** dialog button order = Cancel first (with autofocus), then the destructive action, as in this ticket and PLAN_OVERVIEW line 166 ("Cancel first in dialogs"). Update SPEC §6 and the glass_dialog.dart doc to match. The developer may reverse this at check-in.

**Phase 1 (now, parallel with T-024; Designer codes):**
- glass_sheet.dart: `showGlassSheet<T>(context, {title, builder})`: slide 300/200 ms, 8 dp from edges, Back closes, pads by `viewInsets` (shell does not resize). No Opacity above Glass.
- lib/app/map/country_sheet.dart: GlassSheet; status buttons -> PillChip (icon + word); visits +/- -> 48 dp Press circles; notes -> glass AppTextField. Keep `showCountrySheet` signature.
- country_search_page.dart, quick_pick_page.dart (StatusChip -> PillChip), backup_banner.dart (GlassBanner; keep constructor).
- stats_tab_view.dart: NumeralBlock + GlassCard (dimmed tails), GlassEntrance stagger, "Share my map" AppButton. shell.dart: stronger dim on Stats/Settings if map labels show through.
- settings_tab_view.dart: GlassToggle row, ListRow for credits/licences, `confirmDeleteAll` on `showGlassDialog`. Theme row already gone (test only).
- theme.dart: SnackBarThemeData (floating, bgRaised, radius, Outfit).
- bootstrap_error_view.dart, app_text_field.dart -> glass tokens.
- Share: only the chrome in share_page.dart (tokens, frame, button, loading/error). T-026 owns share_card.dart; T-027 adds chips to share_page after T-025 Phase 1.
- Delete when unused: app_card.dart, app_pressable.dart, status_chip.dart, lib/app/widgets/round_icon_button.dart.

**Phase 2 (after T-024 lands):** credits_sheet.dart -> showGlassSheet (keep T-024 lines); per-dot fade (`prepareDots` writes `fadeEnd = max(dotFadeEnd[class], min(readableZoom(w), 9))`, zoom-top-level interpolate with stops every 0.5, data outputs; check both SDKs, fallback step per class); globe + flat dot tap (add `countries-dot` to the tap handlers); flat-map attribution if T-024 did not add it; seamless `paintHatch`; map files off the compatibility layer.

**Compatibility layer removal (Phase 2 order):** migrate map files; share_card.dart `AppColors.light` -> local consts (same values); delete colors/typography/spacing/motion.dart, Motion aliases, `buildTheme` Brightness param (update main.dart + 6 tests); keep status.dart domain types, remove `color(Brightness)`, light/dark; update design.dart exports and glass_tokens_test.dart:40-41.

**Tests:** new t025_views_test.dart (no theme row, dialog order + Cancel autofocus, chips icon + word, 48 dp, no overflow at 2.0 text on sheet/search/stats/settings/quick pick/banner, numerals cap 1.3x, stagger + 0 ms reduce motion, floating snacks); fix finders in t020_views, t021_views, app_ui, components, area_layer tests; new t025_shots_test.dart (`.shots/t25_*.png`), delete t020/t021 shot tests and old light pngs. Phase 2: Monaco/Vatican fadeEnd ≥ ~8.5, SGP class 2, expression shape, dot tap calls select, nothing imports removed files.

**Device:** country sheet with keyboard; glass in sheets/dialogs during open/close; Stats text over labels (flat + globe); 200% text; reduce motion; Stats entrance p90; Phase 2: Monaco dot to ~z9, globe dot tap, attribution, hatch joins. LESSONS: change no marks.

**Order:** T-025 Phase 1 -> T-027 share filter -> T-026.

## Phase 1 build (Designer, 2026-12-04)
analyze 0 in its files (9 only in the T-027 test-first file); 422 tests pass.
- Country sheet: showGlassSheet > GlassSheet (title, Close) > STATUS + Clear > 3 PillChips > Year > Visits (48 dp Press circles) > Notes. Signature kept.
- Stats: hero GlassCard NumeralBlock "N of 197" + rule note; "%" and "x of 6" side by side (stacked at large text); "Share my map" button; errors GlassBanner.
- Settings: 3 GlassCards (Countries + GlassToggle, About ListRows, Data destructive); `confirmDeleteAll` on showGlassDialog.
- Search ListRows; quick pick check ring rows, locked row PillChip; BackupBanner = GlassBanner + `footer` slot; bootstrap error + share chrome on glass tokens.
- Values: shell dim 65% (SPEC 50%; map labels crossed the title in shots). Snacks floating, bgRaised, radius 16, hairline rim, 8 dp above the pill.
- Motion: sheet 300/200 ms easeOutCubic/easeInCubic, transform only, 0 ms reduce motion; Stats stagger 80 ms, 280 ms, reduce motion 120 ms fade.
- Shared fixes: GlassEntrance starts only when TickerMode is on (was playing hidden at start); Glass keeps semantics during the fade (`alwaysIncludeSemantics`).
- Docs: SPEC §6 + glass_dialog.dart: Cancel first with autofocus. PROJECT_CONTEXT Design system line added.
- Shared test edits: app_ui_test:231, map_logic_test ~269, t020_logic_test:25, t021_views_test:63, components_test (StatusChip/AppCard tests removed).
- New tests: t025_views_test.dart, t025_shots_test.dart (17 `.shots/t25_*.png`, checked by eye). Deleted: app_card, app_pressable, status_chip, round_icon_button, t020/t021 shot tests and old pngs.
- Open: no drag-to-close on the sheet; no device shots (65% dim, glass during sheet slide); Licences opens Material's page; `Space` still used in quick pick (Phase 2).

Device run 1 (2026-12-04): BLOCKED, adb `unauthorized` (developer step). Starting Stats: 3% / 6 of 197 / 3 of 6 / Territories off. Phone settings unchanged (font_scale 1.0, animator scales 1.0).

## Review (Phase 1)
Review 1 (2026-12-04): NEEDS_FIXES.
- [Designer] backup_banner.dart:39-51: at 200% text the off "Back up" button breaks one letter per line (`.shots/t25_banner_200.png`); two Flexible in a Row inside a narrow Wrap. Fix: Wrap (or column at large text) so the label never breaks; add a t025_views check; retake the shot.
- Passed: glass rules, showGlassSheet, dialog order + autofocus, PillChip, 48 dp, snacks, TickerMode fix, alwaysIncludeSemantics, deleted components unused, shared test edits keep intent. 65% dim acceptable; a fake-map bar still crosses the title in shots: device check open.

Fix loop 1 (Designer, 2026-12-04): backup_banner.dart inner Row/Flexible -> Wrap; at 2.0 "Coming soon" wraps, "Back up" stays on one line (`.shots/t25_banner_200.png`). New t025_views test "banner at 200% text" (fails with the old Row). 14 view + 17 shot tests pass. Note: at 2.0 the off button sits slightly right of "Coming soon" (padding).
Review 2 (2026-12-04): PASS. backup_banner.dart:40-52 Wrap fixes the break; test t025_views_test.dart:217 passes; 1.0 shot unchanged. Phase 1 waits for the device check (adb unauthorized).

## Phase 2 build (Builder opus, 2026-12-04)
analyze 0; 453 pass, 38 skip; t023/t024/t025/t027 shots pass; only intended shot diffs ("Natural Earth" line, legend hatch reaches corners).
- credits_sheet.dart on showGlassSheet + glass tokens, all T-024 lines kept.
- Dot fade: `prepareDots` writes `fadeEnd`; `dotOpacityExpression` zoom interpolate, stops every 0.5 (z2..z9), data outputs on `fadeEnd`; no fallback needed. Values: Vatican 9.0 (cap), Monaco 7.59 (NE 50m shape is larger than the real country, so it reads at 12 px sooner), San Marino 6.35, SGP 6.0 (class 2). CEO: keep the formula (dot shows until the shape itself is readable); no Monaco floor.
- Dot tap: MapLibre dot `onClick` (first iso3 per tap; a dot under half opacity passes the tap to the fill); Mapbox `country-dot-tap` interaction (faded dot queries the fill). New `dotTapIso3`.
- Flat attribution "Natural Earth" in the strip (globe none).
- hatch_tile.dart lines run past the edges (no seam); unused `HatchSwatch` deleted. Test checks equal ink per row/column within 8% (old tile fails).
- Compatibility layer removed (colors/typography/spacing/motion.dart, Motion aliases, `color(Brightness)`, light/dark, `buildTheme` param); share_card same values; new `Gap.maxContent`, `Gap.edgeFor`. New test/app/t025_logic_test.dart (11). PROJECT_CONTEXT line 60 updated.
- Left: Brightness switching still in probes (`styleAssetFor`, Mapbox `_styleFor`) = dead code; `maplibre_style_light.json` still ships. Device checks open.

Review 3 (Phase 2, 2026-12-04): NEEDS_FIXES.
- [Builder] maplibre_probe.dart:25-27, 68, 162-166, 197-213 + pubspec.yaml:49 + assets/m0/maplibre_style_light.json + probe_fixes_test.dart:44-48: dead Brightness switch (theme.dart:8 is always dark). Delete `styleAssetFor` + the light JSON + pubspec line; load the dark style via one cached Future; drop the build() brightness check; test only the dark asset.
- [Builder] mapbox_probe.dart:43-46, 108-149: dead `_brightness`, `_loadedBrightness`, `_initialBrightness`, `_styleFor`, `_onThemeChanged`. Use `styleUri: mb.MapboxStyles.DARK`; keep `_ready`/`_onStyleLoaded` flow; small diff.
- [Builder] t025_logic_test.dart:125-137: no test for the MapLibre one-tap guard (`_tap`/`_tapTaken`, maplibre_probe.dart:83-91): two sync `handleDotTap` calls -> one iso3; after a microtask -> sends again.
- Non-blocking: glass_tokens.dart:152-153 double blank line.
- Passed: dot fade on both SDKs, dot tap logic, filtered countries have no dot, attribution, seamless hatch + test, compat layer fully removed (regex guard), share_card values identical. 100 related tests pass.
CEO (developer away, told the CEO to decide): fix loop 2 runs; it is dead-code removal + one test, low risk.
Fix loop 2 (Builder, 2026-12-04): maplibre_probe `darkStyleAsset` + one cached `_styleLoad ??= _loadStyle()` (green path unchanged); light style asset + pubspec line deleted (`git rm`); mapbox_probe brightness fields/`_styleFor`/`_onThemeChanged` deleted, `styleUri: mb.MapboxStyles.DARK`, `_ready`/`_onStyleLoaded` unchanged; new one-tap guard test; probe_fixes_test checks `darkStyleAsset`; blank line removed. analyze 0; 453 pass, 38 skip, 0 fail. Note: a failed MapLibre style load has no retry now (the style is a bundled asset; before, only a theme change retried). CEO: accepted.
Review 4 (2026-12-04): PASS. 3 items closed; green branch and globe `_ready`/`_onStyleLoaded` unchanged; no reference to the light style left; guard test fails without the guard and without the microtask reset. Device checks open.

## Acceptance criteria
- [x] Every screen uses the glass components and Outfit; no old light-style widgets remain.
- [x] Targets 48 dp; status never colour only; no overflow at 200% text (large numerals capped).
- [x] Staggered entry on Stats; reduce-motion respected.
- [x] Shots for every screen reviewed.

## Plan (Planner)
## Design (Designer)
## Build notes (Builder)
## Test report (Tester)
Device run (2026-12-04): FAIL, one defect. PASS at 100% + 200%: country sheet (above keyboard), search, stats, settings, credits sheet, map legend, delete dialog (Cancel first). No marks changed (10 of 197); font_scale back to 1.0. Shots `.shots/t25d_*-android.png`.
- FAIL [Designer]: 200% quick pick "Wishlist" chip breaks the word ("Wishli / st"), `.shots/t28d_marks_200-android.png`. Cause: quick_pick_page.dart:248-252 `Flexible(flex: 2)` caps the chip; pill_chip.dart:61 label `Flexible` wraps. Fix: no flex cap on the chip or no label wrap; add a 200% test for the locked row.
- Not blocking (deferred): glass dialog shows text behind it; a sheet opened from search leaves the country under the sheet.
- Not tested: BackupBanner, first-run quick pick, reduce motion, Stats p90, glass mid-slide.
Fix loop 3 (Designer, 2026-12-04): `_LockedRow` (quick_pick_page.dart:246-251) name `Expanded`, chip in `IntrinsicWidth` (was `Flexible(flex: 2)`); PillChip unchanged (only other caller, country sheet, uses a Wrap). New 200% test in t025_views_test.dart (long name + Wishlist, one-line label, no overflow; fails on old layout). analyze 0; 461 pass, 43 skip. The Designer ran `git stash`/pop (no loss found; LESSONS line added).
CEO: fix loop 3 (fix_loops was at 2). Developer back and wants short updates; one-line fix, so the CEO goes on and tells the developer.
## Review verdict (Reviewer)
Review (fix loop 3, 2026-12-04): PASS. Chip ~180 dp at 200%, name keeps ~130 dp on 360 dp; test meaningful; skipLabel, busy, TalkBack labels intact after the stash/pop. analyze 0; t025/t028/quick pick 266 pass.

## Developer sign-off
- [x] Approved on: 2026-12-04
