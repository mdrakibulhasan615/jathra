---
id: T-020
title: m1-search-stats-settings
status: DONE
milestone: MVP
complexity: normal
tdd: false
ui: true
designer_codes: true
depends_on: [T-010]
completed: 2026-12-03
fix_loops: 3
---
✅ DONE 2026-12-03

# T-020 m1-search-stats-settings

## Goal
Part b of the country logging group (split from T-010 on 2026-12-01). GEO-01 search, GEO-04 stats, GEO-05 territory switch, settings.
Plan (from the T-010 plan): search page querying the `countries` table (name contains, case-insensitive); picking a result centres the map (`session.focus`) and opens the country sheet; new asset `assets/geo/country_centers.v1.json` ({iso3:[lon,lat,zoom]}) made deterministically by `scripts/build_countries.mjs`; stats tab: `watchStats` stream, countries (been + lived count, wishlist does not), continents, percent of the world (default total 197, D19), territory switch (`include_territories` in meta; Antarctica never counts), `StatsText.build(Stats)` pure Dart; settings tab: theme Light/Dark/System with the existing `ShatterTransition`, territory switch, credits sheet (reuse `areaCredit`), map info, "Delete all my data" (confirm dialog; calls `deleteAll`; T-013 extends it).

## Acceptance criteria
- [x] Search finds "Mal" and centres the map on the country; the sheet opens.
- [x] Stats show countries, continents and percent; Lived counts as visited, Wishlist does not; total 197 by default; the territory switch changes the total; Antarctica never counts.
- [x] Settings: theme switch works; credits sheet opens; delete all asks for confirmation and clears marks, prompt counters and stats; the map repaints.
- [x] Targets 48 dp; status never by colour alone; no overflow at 200% text.

## Plan (Planner)
Planner, 2026-12-03. BLOCKING: none.

**Facts from the code (use these, do not rebuild them)**
- `repo.watchStats({includeTerritories})` exists. It counts been + lived, excludes Antarctica, uses `countsByDefault` (197) when the switch is off. Do not change it.
- `repo.deleteAll()` exists. It hard-deletes places, area marks, and the prompt keys `entries_at_dismiss` and `backup_prompt_dismissed_at`. The map and stats repaint with no new code (drift watchers send again).
- `SettingsService` has `includeTerritories` and `setIncludeTerritories`, but no stream.
- `MapSession.focus(lon, lat, zoom)` exists and moves the active probe (flat or globe).
- `_ThemeSwitch` (Light/Dark/System with `ShatterTransition.switchTo`) is private in `lib/design/demo/design_demo_screen.dart`. `main.dart` saves the theme through `_theme` → `_saveTheme`.
- `areaCreditText` and `areaCredit` are in `lib/m0/area_credit.dart`. The `Inter` licence is registered in `main.dart`.
- NE 50m properties have `LABEL_X`, `LABEL_Y`, `MIN_LABEL` (e.g. FRA 2.55/46.70/1.7, MYS 113.84/2.53/3, KIR -157.38/1.82/5). The label point avoids the overseas bbox and 180° problems.

**Designer codes (designer_codes: true)**
1. `lib/design/components/theme_switch.dart` (NEW): move `_ThemeSwitch` here as public `ThemeSwitch`. `design_demo_screen.dart` imports it. No behaviour change.
2. `lib/app/search/country_search_page.dart` (NEW): full-screen route, autofocused `AppTextField`, result list (48 dp rows), empty state "No country found", back action. No status in rows (MVP).
3. `lib/app/stats/stats_tab_view.dart` (NEW, view only): countries "12 of 197", percent, continents "3 of 6", rule note ("Lived counts. Wishlist does not. Territories: off. Change in Settings."). Use `AppCard`, `AppScaffold`.
4. `lib/app/settings/settings_tab_view.dart` (NEW, view only): Appearance (`ThemeSwitch`), Countries (territory `Switch` with label + subtitle), About (Credits, Map info, Licences → `showLicensePage`), Data ("Delete all my data", destructive style), debug button only when `!kReleaseMode` (move from `main.dart`).
5. `lib/app/settings/credits_sheet.dart` (NEW): `showCreditsSheet(context)`: `areaCreditText` FutureBuilder (fallback `areaCredit`), "Country shapes: Natural Earth (public domain)", map info (flat: MapLibre, own style, offline; globe: Mapbox, online). Copy the layout of the M0 sheet in `map_test_page.dart` (about lines 585-620). Leave the M0 page as it is.
6. Delete-all confirm dialog: says it cannot be undone; Cancel is the default; the confirm button has a label.
7. `map_tab_view.dart`: add `VoidCallback? onSearch` and a search `RoundIconButton` (tooltip/semantics "Search countries").

**Builder wires**
1. `scripts/build_countries.mjs`: also write `assets/geo/country_centers.v1.json` = `{iso3: [lon, lat, zoom]}` for every row of countries.v1.json. lon = `LABEL_X`, lat = `LABEL_Y` (4 decimals); zoom = clamp(`MIN_LABEL` + 0.5, 2, 7) (1 decimal). Sorted keys, deterministic. `fail()` if no label point. Print sha256. Add the asset to `pubspec.yaml`.
2. `lib/data/country_centers.dart` (NEW, pure): `typedef Center = ({double lon, double lat, double zoom}); Map<String, Center> parseCountryCenters(String json)`; `FormatException` on a bad shape.
3. `bootstrap.dart`: `AppServices.centers` and a `loadCentersJson` seam. Soft load: on failure use `{}` and log with `safeError`.
4. `lib/app/search/country_search.dart` (NEW, pure): `searchCountries(Map<String,String> names, String query)` on the in-memory `countryNames`. Name contains, case-insensitive, after `trim()`. Empty → []. Prefix matches first, then A-Z. Comment: `shortcut: no accent folding ("Cote" misses "Côte d'Ivoire"), add a fold map if testers ask`.
5. `map_tab.dart`: `_search()` pushes the page, waits for `String? iso3`; on a result `centers[iso3]` → `session.focus(...)`, then `_open(iso3)`. Keep the `_sheetOpen` guard.
6. `settings_service.dart`: `Stream<bool> watchIncludeTerritories()` (drift `watchSingleOrNull` on the meta key, `== 'true'`).
7. `lib/app/stats/stats_tab.dart` (NEW, stateful): subscribe to `watchIncludeTerritories()`; on each value cancel the old stats subscription and subscribe to `repo.watchStats(includeTerritories: v)` (no `asyncExpand`). Pass `StatsText.build(stats)` to the view. On error: `safeError` + fixed text.
8. `lib/data/stats.dart`: add pure `StatsText`.
9. `lib/app/settings/settings_tab.dart` (NEW): switch → `setIncludeTerritories`; credits → `showCreditsSheet`; delete all → confirm → `repo.deleteAll()` → SnackBar "All marks deleted." Disable the button while it runs. On error: `safeError` + "Not deleted. Try again."
10. `main.dart`: replace `PlaceholderTab` and `_SettingsTab` with `StatsTab()` and `SettingsTab()`. Delete `_SettingsTab`.

**Interfaces**
- `class StatsText { final String countries, percent, continents; static StatsText build(Stats s); }`. countries "12 of 197"; continents "3 of 6" (max 6, no Antarctica); percent: 0 → "0%", (0, 0.01) → "<1%", (0.99, 1) → "99%", 1 → "100%", else round; total 0 → "0%". T-021 reuses it.
- `Stream<bool> SettingsService.watchIncludeTerritories()`; `searchCountries(...)`; `parseCountryCenters(...)`; `MapTabView({..., VoidCallback? onSearch})`; `showCreditsSheet(BuildContext)`; `ThemeSwitch()`.

**Data flow**
1. Search: tap → `searchCountries` on each change → tap row → pop iso3 → `session.focus(center)` → `_open(iso3)`.
2. Stats: `meta.include_territories` → `watchIncludeTerritories` → resubscribe `watchStats(v)` → `StatsText.build` → view.
3. Territory switch → `setIncludeTerritories` → meta row changes → stats total changes. No direct link between tabs.
4. Theme: `ThemeSwitch` → `ShatterTransition.switchTo` → `_theme.setMode` → `_saveTheme`.
5. Delete all: confirm → `deleteAll()` (transaction) → watchers send again → marks clear, stats 0. `theme_mode`, `include_territories`, `quick_pick_done`, `guest_id`, `schema_version` stay.

**Edge cases**
- Empty query, no result, or iso3 with no centre: open the sheet with no camera move.
- Globe showing: focus goes to the active probe.
- Double tap on result or delete: `_sheetOpen` guard and disabled button.
- deleteAll fails: rollback, fixed SnackBar. No error text in UI or logs.
- Stats before first value: show "–", not "0 of 0".
- 200% text: figures and rows wrap; test the switch row at 360 px. Reduce-motion: ThemeSwitch handles it.

**Tests (logic needs unit tests)**
1. `searchCountries`: "Mal" → Malaysia, Mali, Malta, Malawi, prefix first; case-insensitive; empty → []; trim; no match → [].
2. `StatsText.build`: 0/197, 1/197 "<1%", 196/197 "99%", 197/197 "100%", total 0, continents text.
3. `parseCountryCenters`: valid, bad shape → FormatException. Asset test: keys = iso3 set of countries.v1.json; lon/lat/zoom in range.
4. `watchIncludeTerritories`: false at start, true after set.
5. Stats tab (in-memory DB): been + lived count, wishlist not; total 197; switch on → total grows, ATA never counts; deleteAll → 0.
6. Map tab: search → "Malaysia" → fake probe gets `focus(113.8…, 2.5…, z)` and the sheet opens.
7. Settings: Cancel keeps rows; Delete clears marks, area marks, prompt keys; theme and territories stay; probe gets empty mark map; credits sheet shows the credit text; ThemeSwitch is in the tab.
8. A11y: targets >= 48 dp; no overflow at 360x640 with 200% text; switch and destructive button have labels.
9. `node scripts/build_countries.mjs` twice → same sha256 for both files. `flutter analyze` clean, `flutter test` passes.

**Risks (none blocking)**
- `deleteAll` hard-deletes; after T-011 the server rows stay. T-013 must change it (noted in T-013).
- `MIN_LABEL` zoom is a heuristic: check Russia, Vatican, Kiribati, Fiji on the phone.
- No accent folding in search (shortcut comment).
- Territory switch is in Settings only; Stats shows a note (default: no second switch).

## Design (Designer)
Designer, 2026-12-03. All 7 items coded. `flutter analyze` clean. `flutter test -j 1`: 322 pass (16 new in `test/app/t020_views_test.dart`). No screenshot (no adb device, ES1).
WARNING: parallel `flutter test` fails 2 timing tests in `test/data/places_repository_test.dart` (1000 marks < 1 s, remap < 300 ms). They pass alone and with `-j 1`. No DB code changed.

**Files**
- New: `lib/design/components/theme_switch.dart` (exported from design.dart), `lib/app/search/country_search_page.dart`, `lib/app/stats/stats_tab_view.dart`, `lib/app/settings/settings_tab_view.dart`, `lib/app/settings/credits_sheet.dart`, `test/app/t020_views_test.dart`.
- Changed: `design_demo_screen.dart` (uses `ThemeSwitch`), `map_tab_view.dart` (`onSearch`), `app_button.dart` (destructive variant, autofocus), `app_pressable.dart` (autofocus), `app_text_field.dart` (autofocus, textInputAction, hintText).

**Design**
- No new tokens. New `AppButtonVariant.destructive`: `c.error` text, 1.5 px error border, always an icon.
- Search: "Country name" field with autofocus, live status line ("4 countries" / "No country found"), 48 dp rows with chevron. The field scrolls with the results (AppScaffold).
- Stats: 3 figure cards (percent in display style) and a rule note. Null → "–" (screen reader: "Countries: not known yet"). Error row: icon + fixed text.
- Settings: Appearance, Countries (toggle row, check/cross on thumb), About ("Credits and map info" in one sheet, Licences), Data (destructive button + "cannot be undone" note; `deleting` shows a spinner and blocks taps), Debug only when `!kReleaseMode`.
- Delete dialog: Cancel has first focus; tap outside → false.
- Motion: none new (`Motion.of` already used).

**Signatures for the Builder**
- `typedef CountryHit = ({String iso3, String name});`
- `Future<String?> pushCountrySearch(BuildContext, {required List<CountryHit> Function(String query) search})`. Pops once. `searchCountries` must return `List<CountryHit>`.
- `StatsTabView({String? countries, String? percent, String? continents, required bool includeTerritories, String? error})`.
- `SettingsTabView({required bool includeTerritories, required ValueChanged<bool>? onIncludeTerritories, required VoidCallback onCredits, required VoidCallback onDeleteAll, bool deleting = false})`. The view opens Licences and Debug itself.
- `Future<bool> confirmDeleteAll(BuildContext)`; `Future<void> showCreditsSheet(BuildContext)`; `MapTabView({..., VoidCallback? onSearch})`; `ThemeSwitch({Key? key})`.

**Open points**
1. The Builder deletes `_SettingsTab` from `main.dart`.
2. If SOURCES.json does not load, the credits sheet shows the Natural Earth line 2 times (`areaCredit` contains it). Builder: fix (show the fallback without the duplicate line).
3. TalkBack and phone screen not checked.
Fix loop 3 (2026-12-03): credits sheet splits the text on "\n"; one Text per line with `Space.s8` between them; `creditBody()` unchanged. New check in `t020_views_test.dart` (Malaysia and Brunei are 2 Text widgets). Shot `t20_credits_sheet.png` made again: gap shows. analyze clean; `-j 1 test/app`: 71 pass, 12 skip.
## Build notes (Builder)
Builder, 2026-12-03. `flutter analyze` clean. `flutter test -j 1`: 339 pass, 0 fail (the 2 timing tests also pass).
- New: `lib/data/country_centers.dart`, `lib/app/search/country_search.dart`, `lib/app/stats/stats_tab.dart`, `lib/app/settings/settings_tab.dart`, `test/app/t020_logic_test.dart` (17 tests), `assets/geo/country_centers.v1.json`.
- Changed: `scripts/build_countries.mjs`, `pubspec.yaml`, `lib/data/stats.dart` (`StatsText`), `lib/data/data.dart`, `lib/app/bootstrap.dart` (soft centres load, `safeError`), `lib/app/settings/settings_service.dart`, `lib/app/map/map_tab.dart`, `lib/app/settings/credits_sheet.dart`, `lib/main.dart` (`_SettingsTab` deleted).
- `build_countries.mjs` run 2 times, stable sha256: centres `8b48bb3e…3796b`; `countries.v1.json` unchanged `08807055…2a63`.
- Deviations: typedef `CountryCenter` (Flutter has a `Center` widget). `AppServices.centers` is optional (default `{}`). Credits: new `creditBody()` removes the Natural Earth clause from the fallback, so the line shows once.
- Fix loop 1 (2026-12-03): `map_tab.dart` `_searchOpen` flag (try/finally) + double-tap test; `CountryHit` moved to `country_search.dart`; fakes moved to `test/app/fakes.dart`; `PlaceholderTab` deleted (shell test uses `Text` stand-ins). analyze clean, 341/341 with `-j 1`.
- Fix loop 3 (2026-12-03): no product slowdown and no stray test processes; cause = cold JIT + machine load. `places_repository_test.dart` only: untimed warm-up before both timed runs (remap: warm-up on `w*`→`v*` rows, timed on new `o*` rows; 1000 marks: warm-up on a fresh in-memory DB). Budgets unchanged. Remap alone x3 (warm-up/timed): 142/80, 145/90, 166/96 ms. analyze clean; `-j 1`: 341 pass, 12 skip, 0 fail. Risk: heavy machine load can still fail the timed runs.
- Open: T-020 widget tests do not use `runAsync` (hung with drift); they pump the fake zone and close the DB with `closeDb(t, db)`. `t020_logic_test.dart` imports `FakeProbe`/`FakeRepo` from `map_logic_test.dart`. The Builder stopped 2 hung `flutter_tester` processes from its own runs. Not checked: phone zoom for Russia, Vatican, Kiribati, Fiji.
## Test report (Tester)
Tester, 2026-12-03. PASS.
- `flutter analyze` clean. `flutter test -j 1`: 341 pass, 0 fail (2 new error-path tests in `t020_logic_test.dart`: failed deleteAll, failed stats stream; no error detail in UI). `build_countries.mjs` x2 stable; `countries.v1.json` diff empty. `flutter build apk --debug` passes; APK holds `country_centers.v1.json`.
- WARNING (old tests, not T-020): parallel `flutter test` can fail "5000 pairs … under 300 ms" and "1000 marks … under 1 s" in `places_repository_test.dart`. Root cause: CPU contention from many isolates + cold JIT on first run (parallel cold 1531-1579 ms / 390-417 ms; alone 226-486 ms / 91-152 ms). Code is not slow. Fix (Builder, test file only): add a warm-up run or skip timing checks in parallel runs; do not raise the budget.
- AC1-AC3 pass. AC4 (48 dp, labels, 200% text at 360x640) passes in widget tests only. Plan tests 1-9 covered.
- Fix loop 1 (2026-12-03): PASS. 12 shots in `.shots/t20_*.png` (search empty/mal/none, stats values/placeholder/error, settings light/dark/deleting, delete dialog, credits sheet, settings 200% at 360x640). Real Inter text, icons render, no overflow, dark mode correct. analyze clean; `-j 1`: 341 pass, 12 skipped (shots), 0 fail. Re-run: `flutter test test/app/t020_shots_test.dart --dart-define=SHOTS=true`. Minor (Designer): 200% text truncates "System" to "Sys..." in ThemeSwitch; credits sheet has no gap between the Malaysia and Brunei lines. Deleting state shows an hourglass (reduce-motion path, `app_button.dart:63`). `t020_shots_test.dart` imports helpers from `t020_views_test.dart`.
- Fix loop 3 (2026-12-03): PASS. analyze clean; `-j 1`: 341 pass, 12 skip, 0 fail; parallel run also 341 pass, 0 fail. `places_repository_test.dart` alone x3: 39 pass each. Timed runs do real work (remap asserts 5000 on new `o*` rows); budgets unchanged. Credits shot: clear gap between the lines. No hung test process.
- Not tested: phone screen, TalkBack (ES1), zoom for Russia/Vatican/Kiribati/Fiji, theme save through `_saveTheme`.
## Review verdict (Reviewer)
Review 1, 2026-12-03: NEEDS_FIXES.
BLOCKING:
- [Tester] No T-020 screenshots in `.shots/`. Render PNGs from widget tests with the real Inter font, save as `.shots/t20_*.png`: search (empty, "Mal", no result), stats (values, "–", error), settings (light, dark), delete dialog, deleting state, credits sheet, one 200% text image at 360x640. Then the Reviewer does a look check only.
Evidence: analyze clean; 341/341 with `-j 1`; AC1-AC4 met; deleteAll in one transaction behind confirm; `safeError` + fixed UI text; no stream leak; asset deterministic (244 keys); a11y tests present; `_SettingsTab` gone.
Non-blocking (sent to the Builder with the fix):
- `lib/app/map/map_tab.dart:81`: fast double tap opens 2 search pages. Add a busy flag.
- `lib/app/search/country_search.dart:1`: pure logic imports `CountryHit` from the UI page. Move the typedef.
- `test/app/t020_logic_test.dart:21`: fakes imported from another test. Move to `test/app/fakes.dart`.
- `lib/app/shell.dart:86`: `PlaceholderTab` used only by tests.
- `.shots$1.png`: old stray file (developer decides).

Review 2, 2026-12-03: NEEDS_FIXES. fix_loops = 2: consult the developer.
BLOCKING:
- [Builder] `test/data/places_repository_test.dart:365` (also :378): `flutter test -j 1` gives 340 pass, 12 skip, 1 fail ("5000 pairs … under 300 ms"). It fails alone 3 times in a row (378, 390, 404 ms) with no other test process. T-020 did not change the repository. Fix: add an untimed warm-up run before the timed run in both timing tests; do not raise the budget; if it still fails, find the slowdown in `remapAreaIds`.
Non-blocking:
- [Designer] ThemeSwitch "Sys..." at 200% text (icon and semantics label stay). POST_MVP: wrap the label or show icons only at large scale.
- [Designer] credits sheet: no gap between the Malaysia and Brunei lines. Split on "\n" and use the paragraph gap.
- Deleting state: hourglass only, semantics label stays. Acceptable.
Evidence: 12 shots pass the look check; fix-loop-1 diff correct; analyze clean. Shots use `fakeSearch` (order not real A-Z; unit tests cover it).
Review 3, 2026-12-03: PASS. No blocking items. Warm-ups untimed, timed runs do real work, budgets 300 ms / 1 s unchanged; credits split with `Space.s8`, `creditBody()` unchanged; shot shows the gap; analyze clean; `-j 1`: 341 pass, 12 skip, 0 fail. Not checked: timing under heavy load.
Developer (2026-12-03): approved fix loop 3. Builder: warm-up in both timing tests, then find the `remapAreaIds` slowdown if it still fails. Designer: credits sheet gap. "Sys..." at 200% text goes to Deferred Recommendations (POST_MVP).

## Developer sign-off
- [x] Approved on: 2026-12-03
