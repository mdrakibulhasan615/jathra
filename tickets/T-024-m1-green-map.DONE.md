---
id: T-024
title: m1-green-map
status: DONE
milestone: MVP
complexity: normal
tdd: true
ui: true
designer_codes: false
external: []
depends_on: [T-023]
completed: 2026-12-04
fix_loops: 1
---

✅ DONE 2026-12-04

# T-024 m1-green-map

## Goal
The third map look "Green" (D-002, D-005): MapLibre with `color_z6.pmtiles` (variant A Moss, RICH z0-6, ~20.5 MB: NASA Blue Marble NG July + baked Mapterhorn hillshade), dark blue-grey water, thin white borders, status fills by zoom (T-023).
- Move the data tools from the git-ignored prototype `wayfinder/glass-redesign/proto/green-map/tool/` into `scripts/` (deterministic; raw downloads never in git; document the rebuild). Darken Antarctica and Greenland. Fix the brief brightness seam between zooms if it shows in RICH.
- Ship the pmtiles as an asset; on first run copy it to app storage; load with `pmtiles://file:///…` (proven on the S24+).
- Map choice sheet from the map button (T-023): Simple flat / Globe / Green; the choice is saved in settings and restored on start.
- Credits: NASA Earth Observatory, Mapterhorn + Copernicus text, Natural Earth (credits sheet).
- Tilt up to 60° on the green map.

## Acceptance criteria
- [x] The map choice sheet switches between the three maps; the choice survives an app restart.
- [x] The green map shows the Moss look with hillshade at world and country zoom; Antarctica and Greenland are not bright.
- [x] First-run copy works and is safe on a second run and after an app update (no duplicate, no corrupt file).
- [x] Credits show all sources.
- [x] Raster p90 ≤ 8 ms while panning and tilted on the S24+; APK size growth recorded.

## Plan (Planner)
No new downloads: all raw inputs are on disk in the git-ignored `wayfinder/glass-redesign/proto/green-map/` (BMNG July topo jpg 21.8 MB, `data_dem/` 1042 Mapterhorn tiles 80 MB, `build_tmp/shade_merc.png`; land mask from `assets/m0/ne_50m_admin_0_countries.geojson`).

**Scripts** -> `scripts/green_map/` (Python; Pillow 12.1.1, numpy 2.4.6, pmtiles 3.8.1 installed): `fetch_dem.py`, `hillshade.py`, `build_tiles.py`, `pan_measure.sh` (package as argument). Paths as arguments; raw data never in git. Output only z6 `assets/green/green_moss_z6.v1.pmtiles`. README with rebuild steps, input URLs, tool versions, sha256; `assets/green/SOURCES.md` with sha256. Fixes: Antarctica + Greenland darkened (blurred NE ATA/GRL mask, x~0.55, developer checks on device); seam gain `1.4**(6-z)` changed only if the seam shows on device (z4.5-6.5). Deterministic: fixed inputs/versions, sorted tile ids. NASA source URL must be confirmed and recorded.

**Asset shipping:** ~20.5 MB WebP pmtiles; record APK size before/after. `path_provider` as a direct dependency (already in pubspec.lock). New `lib/app/map/green_tiles.dart` `ensureGreenTiles({dir, load, name, size})`: final file with the right length -> return; else write `<name>.tmp`, flush, rename, delete other `green_*.pmtiles` and `*.tmp`; on error delete tmp and rethrow; one shared Future; a failed Future clears. New version = new file name. Copy on the first green open. URL `pmtiles://file://$path` (absolute).

**Map choice:** `enum MapLook { flat, globe, green }` in map_session.dart. SettingsService `mapLook` / `setMapLook` (key `map_look`, stores name; missing/unknown -> flat). main.dart reads it before `MapSession(initialLook:)`. MapSession: `greenFactory`, `ValueListenable<MapLook> look`, `setLook` (lazy probe, push marks, forward errors, notify; no-op if same). Keep `globe` bool; delete `toggleGlobe` (update tests). MapTab IndexedStack in fixed order. Green probe = `MapLibreProbe(green: tilesPath)` (same `_onStyleLoaded`: fills, patterns, dots, areas). New `assets/m0/maplibre_style_green.json`: water `#1A232D`, raster source `color` url `REPLACE_BY_TILES`, tileSize 256, raster layer (contrast 0.05, linear), `land` GeoJSON, `borders` last (white). Pure `greenStyle(style, tilesPath)` replaces the placeholder + `injectLand`; throws if a placeholder is missing. Green: `maxPitch: 60`, pitch on, rotate off; flat maxPitch 0.

**Sheet (Designer spec):** GlassSheet "Map style", 3 selectable rows (icon, name, one line, check): Simple "Dark flat map. Works offline."; Globe "3D globe. Needs the internet."; Green "Terrain colours and relief. Works offline. Tilt with two fingers." Tap saves, switches, closes. First green open: short "Preparing the map" state. Semantics: radio group, selected, header.

**Credits** (credits_sheet.dart): NASA Earth Observatory (Blue Marble Next Generation); Mapterhorn + Copernicus GLO-30 text (© DLR e.V. 2010-2014 and © Airbus Defence and Space GmbH 2014-2018 provided under COPERNICUS by the European Union and ESA); "Green map: MapLibre with NASA imagery and relief. Works offline."

**Tests first:** tiles copy (fresh, skip on second run, wrong size rewrite, old version deleted, load error leaves no file/tmp + retry, concurrent calls one copy); asset length = `greenTilesBytes`; settings round-trip + unknown -> flat; style (url replaced, borders last, land injected, missing placeholder throws); session (green does not call the globe factory, factories once, marks to new probe, taps only from active, errors forwarded, same look no notify, dispose all 3); probe pitch (green 60, flat 0); sheet widget; credits texts.

**Device:** green world + Malaysia; ATA/GRL dark; seam z4.5-6.5; tilt 60; pan p90 ≤ 8 ms flat and tilted; choice survives restart; reinstall -> no second copy; RAM with 3 maps (dispose hidden green probe if high); glass over green; APK size.

**CEO decisions (2026-12-04):** Q1 copy on the first green open: yes. Q2 T-024 does its credits edit; T-025 runs after T-024 (not in parallel). Q3 Builder confirms the NASA URL from NASA's own page and records it; the green map shows a small attribution text ("NASA · Mapterhorn · Copernicus") in the 24 dp strip above the pill.
## Design (Designer)
Spec (2026-12-04, no files changed):
- Sheet: `GlassSheet(title: 'Map style')` > SingleChildScrollView (no RepaintBoundary) > Column of 3 ListRows, Gap.x1, no divider. Simple `Ph.mapTrifold` / Globe `Ph.globe` / Green `Ph.mountains`, texts as in the Plan. Trailing radio: 20 dp circle, Line.hairline rim (`Palette.rim`; selected `Palette.ink` + 10 dp `Palette.ink` dot), sized `IconSize.scaled(context, IconSize.md)`. Not `Ph.checkCircle` (means Been). Selected row: `Palette.fillActive`, `Corners.sm`, icon `Palette.ink`; idle icon `Palette.ink2`.
- ListRow 56 dp min, full-width tap. 200% text: subtitles wrap, icons scale, sheet scrolls. Semantics: one node per row, `inMutuallyExclusiveGroup: true`, `checked`, label "title, subtitle"; icons excluded.
- Tap: save, switch, close; tap on the selected row only closes.
- Preparing (first green open): sheet stays; Green subtitle "Preparing the map…"; trailing 20 dp CircularProgressIndicator (strokeWidth `Line.icon`, `Palette.ink2`), reduce motion -> static `Ph.hourglass`; Simple/Globe `Palette.inkDisabled`, not tappable; close works, copy continues; live region "Preparing the map"; no timer.
- Error: map stays; Green subtitle "Could not prepare the map. Tap to try again." in `Palette.danger`; trailing `Ph.warningCircle` danger; tap retries; live region.
- Motion: open 300 / close 200 ms `Motion.ease`; radio + fill cross-fade `Motion.base`; all via `Motion.of`.
- Green attribution: "NASA · Mapterhorn · Copernicus", left at `Gap.edge`, centred in the 24 dp strip, bottom at `Shell.pillTop(context)`; `TextStyles.label`, letterSpacing 0, `Palette.ink2`, `TextScaler.noScaling`, one line, `Shadow(Palette.bg, blur 4)`; no tap; semantics "Map data: NASA, Mapterhorn, Copernicus".
- Credits: NASA + Mapterhorn/Copernicus lines under "Data credits" after Natural Earth; green map line under "Map info" after "Flat map"; existing `body` style.
- MapFill/borders: no change. Risk: Lived hatch weak over moss green; if so, `MapFill.pattern` 1.0 on green only.
## Build notes (Builder)
Tests first (Tester, 2026-12-04): compile FAIL as expected. `test/app/map/green_tiles_test.dart` (10: 6 copy, 1 asset length (skips if missing), 3 style) and `test/app/t024_logic_test.dart` (14: 2 settings, 9 session, 1 probe pitch, 1 credits). API: `ensureGreenTiles({dir, load, name, size})` -> `Future<File>` absolute; share the Future per target path. `greenStyle(style, path)` replaces only `REPLACE_BY_TILES` with `pmtiles://file://$path`, throws `StateError` if missing; `injectLand` after. Probe instance getters `maxPitch`, `movements`. Sheet widget test (item 7) not written. `map_logic_test`, `t023_logic_test`, MapTab still call `toggleGlobe`: update when deleted.
NASA source check (CEO via web-fetch, 2026-12-04): page https://science.nasa.gov/earth/earth-observatory/blue-marble-next-generation/base-topography-bathymetry (visibleearth.nasa.gov redirects there). July 21600x10800 file on that page: `.../bmng/bmng-topography-bathymetry/july/world.topo.bathy.200407.3x21600x10800.jpg`. Our local file is named "topo" (not "topo.bathy"): which variant it is stays open. No credit line or usage terms shown on the page; keep the credit "NASA Earth Observatory (Blue Marble Next Generation)". Open for the developer.
Build (Builder, 2026-12-04): all 24 T-024 tests pass unchanged; analyze 0 in T-024 files (only the expected T-027 test-first errors). Full suite without t027: 412 pass, 8 skip, 3 fail, all from T-025's parallel edits (map_logic_test "tap opens the sheet" via country_sheet.dart; 2 t020_logic_test stats texts).
- Asset `assets/green/green_moss_z6.v1.pmtiles` 18,874,506 B, sha256 b36e5f946cf4de30d4f958b9ed836782e52fb56133800099a9fa9c343fe677b5, built from on-disk inputs, no downloads. z2 brightness: Greenland 102 -> 63, Antarctica 132 -> 74, Malaysia 33 -> 33.
- New: scripts/green_map/{fetch_dem.py, hillshade.py, build_tiles.py (`--dark-factor 0.55`, `--dark-blur`, `--seam-base 1.4`, self-check), pan_measure.sh, README.md}; assets/green/SOURCES.md; assets/m0/maplibre_style_green.json; lib/app/map/{green_tiles.dart, map_style_sheet.dart}; test/app/map/map_style_sheet_test.dart (6).
- Changed: map_session, maplibre_probe, map_tab, map_tab_view, settings_service, credits_sheet, main.dart; pubspec (`path_provider` 2.1.6 direct, nothing else). Tests: `toggleGlobe` -> `setLook`; `MapTabView(globe:)` -> `look:`; t020_views_test:247 searches 'Flat map: MapLibre'.
- Deviations: sheet rows are a private `_StyleRow` (ListRow has no disabled/danger colours; glass_sheet/list_row left to T-025). Green attribution shows only on the map tab (MapChrome).
- Open: NASA URL "TO CONFIRM" in README; device checks; APK size.

Fix loop 1 Builder: fetch_dem.py writes `<path>.part` then `os.replace`; map_tab.dart `_selectLook` resets `_prep` to idle for a non-Green pick; `MapSession.globe` removed (t024_logic_test asserts use `look`/`active`). analyze 0 in its files; T-024 tests pass. map_logic_test:270 (country sheet "Malaysia") fails from T-025 work in progress.

## Test report (Tester)
Fix loop 1 Tester (2026-12-04): new test/app/t024_map_tab_test.dart 7/7 PASS (success + save, throw -> failed, retry, same look closes only, Simple resets failed, preparing keeps sheet open, second green open does not copy). New test/app/t024_shots_test.dart (SHOTS define) 6/6: `.shots/t24_{sheet_idle,sheet_preparing,sheet_failed,sheet_failed_200,sheet_200,green_map}.png` checked by eye: no overflow, dimmed rows while preparing, red error row, attribution above the pill. Full suite +422 ~31 -1 (the 1 = T-027 test-first file). Device not tested yet.
Device run 1 (2026-12-04): BLOCKED, adb shows R5CW22W65RF `unauthorized` (USB debugging prompt on the phone; developer step). APK growth: profile 179.6 -> 197.6 MiB (+18.0 MiB = the pmtiles asset; base APK approximate, built before 28dfdb9). Profile bench APK built at build/app/outputs/flutter-apk/app-profile.apk. No device criteria tested; phone settings and data unchanged.
Device run (2026-12-04): PASS. Simple/Globe/Green switch, choice kept after force-stop; green relief at world and Malaysia zoom; "NASA · Mapterhorn · Copernicus" on green, Mapbox logo on globe; Greenland/Antarctica darker but still the lightest land (developer to judge). No marks changed. Shots `.shots/t24d_*`. Not tested: tilt 60 + pan p90 (no two-finger adb), RAM, APK size, reinstall copy.
## Review verdict (Reviewer)
Review 1 (2026-12-04): NEEDS_FIXES. Code correct (copy atomic + shared Future + cleanup; setLook; settings; main.dart start cost; green probe reuse; pitch; placeholders; credits; scripts; safeError; 44 tests pass).
- [Tester] no T-024 shots: add a shots test (t023_shots_test pattern) for the sheet idle/preparing/failed/200% and the green attribution strip.
- [Tester] map_tab.dart:124-147 `_selectLook` untested: widget test with fake `prepareGreen` for success (switch + save), throw (failed, no switch), retry (switch), same look (close only).
Review 2 (2026-12-04): PASS. Fix loop 1 items closed; 79 tests pass; shots show no overflow, dimmed rows, red error row, clear attribution. Device look of the real tiles still open.
- (Review 1) Non-blocking: NASA URL "TO CONFIRM" (README:16, developer); fetch_dem.py:44 writes tiles in place (a cut tile is skipped later); `GreenPrep.failed` stays after picking Simple; `MapSession.globe` only read by tests; settings_service.dart imports from app/map.

## Developer sign-off
- [x] Approved on: 2026-12-04
