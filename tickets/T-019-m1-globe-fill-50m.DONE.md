---
id: T-019
title: m1-globe-fill-50m
status: DONE
milestone: MVP
complexity: normal
tdd: false
ui: false
designer_codes: false
depends_on: [T-003, T-017]
completed: 2026-12-01
fix_loops: 0
---

# T-019 m1-globe-fill-50m
✅ DONE 2026-12-01
Developer decision (2026-12-01): approved, keep 50m. The globe idle raster p90 line (9.0 ms) is missed by both files today (9.8 vs 9.7 ms); treated as device drift; the idle baseline for later tests is about 9.8 ms on this phone and day.

## Goal
Developer rule (2026-12-01, M0 report decision 3): "switch the globe fill to the finer shapes if the country shapes on the globe do not match, like on the flat map". CEO check: the Mapbox country fill uses the 110m file and does not match the accurate Mapbox basemap coast (`.shots/t3_borneo_map.png`), so the condition is met.
Change the Mapbox probe (globe and flat Mapbox view) to use `assets/m0/ne_50m_admin_0_countries.geojson` (3,083,490 bytes, already in the app for MapLibre) instead of the 110m file. Then check on the S24+: parse and load time through the platform channel, frame times (globe idle, globe drag), and the look of the coast against the basemap.
If the 50m file makes the Mapbox globe slower than the pass line (raster p90 over 9.0 ms, the T-003 globe numbers) or the map load longer than 2 s, report the numbers and keep 110m; the CEO asks the developer.

## Acceptance criteria
- [x] Mapbox probe loads the 50m asset; the 110m asset is no longer loaded by the app (remove it from pubspec if nothing else uses it; check the tests).
- [x] iso3 codes still resolve (same mapping, same non-ISO codes as MapLibre).
- [x] Device check: load time, globe idle and drag raster p90 versus T-003 (7.9-9.0 ms), and a screenshot of one coast (Borneo or Norway) with fill and basemap.
- [x] Tap and status cycle still work on the globe and flat Mapbox view; theme switch keeps the fill.

## Plan (CEO)
One-file change (`lib/m0/mapbox_probe.dart` uses `loadCountries()` with the default 110m asset path; pass `countries50mAsset`), plus test and pubspec cleanup. Small task, normal pipeline: Builder, Tester on the phone, Reviewer.

## Design (Designer)
## Build notes (Builder, 2026-12-01)
- `lib/m0/mapbox_probe.dart` now calls `loadCountries(countries50mAsset)`; `lib/m0/country_layer.dart`: `countriesAsset` (110m) removed; the default of `loadCountries` is the 50m asset. The 110m file is removed from `pubspec.yaml`, `assets/m0/SOURCES.md` and the disk (`git rm`); nothing else used it.
- `test/m0/country_layer_test.dart`: the real-asset iso3 test runs on the 50m file only; it prints the prepared size once: 2,272,118 bytes (raw 3,048,728; about 25% smaller).
- Native call: `GeoJsonSource(data: string)` in one call is the only string path; unchanged (context7 timed out; not over-engineered). iso3 mapping, fill expressions, tap and theme code unchanged.
- 207 tests pass, analyze clean. No phone build. Risk: the 2.2 MB string still crosses the channel as text; the load time is unmeasured until the phone test.
- Tester on the S24+ must check: map load time (pass line 2 s or less), globe idle and drag raster p90 (pass line 9.0 ms or less; T-003 was 7.9-9.0), a coast screenshot (Borneo or Norway) with fill over basemap, tap and status cycle on globe and flat view, theme switch keeps the fill. If a pass line fails: revert to 110m and tell the CEO.

## Build notes (Builder)
## Test report (Tester, device S24+, profile build, 2026-12-01)
Result: FAIL on one pass line (globe idle raster p90 over 9.0 ms), but the A/B shows 50m is NOT the cause. 207 tests pass, analyze clean. Shots `.shots/t19_*-android.png`.
- Load time (map opened to fill drawn; raw screencaps about 4 frames/s, +-0.25 s, slightly high): cold 1.39-1.65 s PASS (line 2 s); warm 1.07-1.29 s; 110m baseline cold 0.78-1.0 s (50m adds about 0.5 s).
- Raster p50 / p90 / p99 (ms; 600-frame window; frames in brackets): globe idle, 12 s no adb: 50m 8.0 / 9.8 / 11.9 (169) vs 110m 7.7 / 9.7 / 11.2 (183); globe drag, 28 swipes: 50m 4.5 / 8.9 / 12.2 (201) vs 110m 4.4 / 9.2 / 10.2 (212); flat pan: 50m 4.6 / 8.3 / 10.6 (243), 110m not run. Globe idle misses the 9.0 line for BOTH files today: the device reads about 0.7 ms higher than in T-003 (9.0); 50m adds about 0.1 ms. Globe drag and flat pan pass. Reverting to 110m would not fix the idle result. (110m baseline built from HEAD c4e0131 extracted to the scratchpad; no product code touched.)
- Memory PSS: 752 MB (50m, flat view); 772 MB (110m, globe view): same level.
- Look (50m vs the T-003 110m shot): the fill follows the basemap coast much better in the dark shots (Borneo, Norway fjords, Malacca strait, Sulawesi). Remaining differences: thin light slivers along some coasts in the light theme (west Borneo, fjord edges); tiny islands missing or small dots (Sulu, Palawan area); narrow fjords and straits slightly coarser than the basemap; borders match basemap lines (the fill hides them only at the fill's own edge). At coast zoom "Globe" already looks flat; at world zoom the globe coast fits well.
- Tap and status cycle PASS (pixel colours after each tap: unmarked grey, been blue, lived green, wishlist amber, unmarked): Norway flat and globe; Malaysia globe (read "MYS: Not visited") and flat; Fiji flat. Theme switch light to dark keeps the fill and the NOR "Been" mark. Criteria: 110m not loaded PASS (builder note and test); iso3 resolves (NOR, MYS, IDN seen) PASS.
- Not tested: Fiji and Malaysia coast in light theme; Fiji on the globe (hard with adb); pinch (double-tap zoom used). Later stats windows include some adb noise: only the clean idle and drag runs count.
- State left behind: the phone has the 110m baseline build installed (app force-stopped); reinstall the 50m build with `flutter run` when needed. A `dart.exe` process may still run (permission to kill it was denied; it may be a user process). Scratch files in the scratchpad `base110` folder.

## Test report (Tester)
## Review verdict (Reviewer, 2026-12-01)
VERDICT: PASS. BLOCKING: none. fix_loops 0.
CEO_RECOMMENDATION: tell the developer that the idle line (9.0 ms) fails for both files today, and ask to accept 50m or reset the idle baseline (one line at DEV_CHECKIN); do not order a second A/B pair.
Evidence: no 110m path or `countriesAsset` remains in lib, test, pubspec, assets, tool or scripts (only `PROJECT_CONTEXT.md` "Open decisions: 110m vs 50m", closed by the CEO); the 110m file deletion is staged; iso3 mapping, fill expressions, tap code and theme code have no diff; the 50m test keeps all earlier checks (equal feature count, unique codes, no `-99`, FRA/NOR, KOS/CYN/SOL/IOA/ATC/AUS); 12/12 tests in that file pass, analyze clean; no reformatting in the T-019 diff (other modified files come from other work). Decision logic: on the same device on the same day idle p90 is 9.8 (50m) vs 9.7 (110m); the 0.1 ms gap is smaller than one-frame noise in a p90 of about 170 frames; on drag 50m is faster (8.9 vs 9.2); returning to 110m would not fix the idle result, so "keep 50m" is correct; load 1.4-1.65 s passes (0.5 s slower than 110m).
Non-blocking: the test has a debug `print`; the explicit `countries50mAsset` argument at `mapbox_probe.dart:120` is not needed; the phone still has the 110m baseline build (reinstall the 50m build before the next device test).
Not checked: no device re-measurement by the reviewer (used the tester's numbers); env.local.json not opened.

## Review verdict (Reviewer)

## Developer sign-off
- [x] Approved on: 2026-12-01
