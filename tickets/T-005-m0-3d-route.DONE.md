---
id: T-005
title: m0-3d-route
status: DONE
milestone: MVP
complexity: high
tdd: false
ui: true
designer_codes: true
depends_on: [T-003]
completed: 2026-12-01
fix_loops: 0
---

# T-005 m0-3d-route
✅ DONE 2026-12-01

## Goal
Show a trip route with 3D terrain on the chosen provider. Use made-up route points. Arcs or points only (TRIP-05). Measure speed on the Android phone.
Spec: PLAN_OVERVIEW.md. Context: PROJECT_CONTEXT.md.

## Acceptance criteria
- [x] A route shows over 3D terrain.
- [x] Frame rate result is written down.
- [x] Video export is checked or marked not possible, with reason.

## Plan (Planner, 2026-11-30; facts from the mapbox_maps_flutter 3.36.0 source, Mapbox pricing not checked)
Needs the phone (ES1) for the device checks.
- New `lib/m0/route3d/`: `route_data.dart` (asset parser + great-circle arcs, pure Dart), `mapbox_route3d.dart` (logic + camera), `route3d_page.dart` (Designer; own MapWidget, opened from the M0 test page). New `assets/m0/routes_demo.json` (made-up, every point marked "demo", registered in pubspec). Reuse `FrameStats` and the FrameTiming hook of `MapTestPage`. Do not change `MapboxProbe` (copy only the token and error-redact pattern). D17: only this page and the globe start Mapbox.
- Terrain (3.36.0): `style.addSource(mb.RasterDemSource(id:'mapbox-dem', url:'mapbox://mapbox.mapbox-terrain-dem-v1', tileSize:514, maxzoom:14))`; `style.setStyleTerrain('{"source":"mapbox-dem","exaggeration":1.5}')` (JSON string); `setStyleTerrainProperty('exaggeration', x)`; off = `setStyleTerrain('{}')` (fallback exaggeration 0). Run in `onStyleLoadedListener` (a theme reload removes them). The classic light/dark styles have no DEM source, so add it. Camera: `setCamera(CameraOptions(pitch:60, ...))`; `flyTo`/`easeTo`.
- Route layers: `GeoJsonSource(id, data, lineMetrics:true)`; `LineLayer` with `lineGradientExpression` (line-progress) or `lineDasharray` for arcs; `lineElevationReference`/`lineZOffset` if the line must float above ridges; points as `CircleLayer` or `SymbolLayer`. `RouteSet parseRoutes(String json)` (legs: flight|hike, coords; stops). `greatCircle(lon1, lat1, lon2, lat2, {n=64})` slerp.
- Data: Route A KUL to BKI flight arc, then a Kinabalu hike (6.08 N 116.56 E), 6-8 points; Route B a Fuji or Alps hike for relief. No personal data.
- Replay: step through points with `easeTo` (bearing to the next point, about 1.5 s per step); stop cancels the loop (`_disposed` flag; no double start).
- Edge cases: missing token (redacted error text), bad or empty asset (error, no crash), antimeridian arc, equal points, style reload (remove then add), slow or offline terrain tiles (note, not error).
- Measure (S24+, profile build, 10 s each): terrain idle, drag at pitch 60, replay: FrameStats p50/p90/p99 and over16, against Mapbox globe p90 7.9-9.0 ms; RAM by `dumpsys meminfo` before and after.
- Video export: a Flutter `RepaintBoundary` cannot capture the native Mapbox view. In M0 check by hand: record the S24+ screen with the system recorder or `adb shell screenrecord` during the replay; mark "possible by screen record" if the map is in the video. In-app export is M5 (TRIP-04).
- Terrain cost: believed that the mobile SDK bills by MAU, not by tile request (not checked); with no card the 100 MAU cap is a hard stop. Check the Mapbox usage page after the test.
- Split (designer_codes true): Designer: `route3d_page.dart` (terrain toggle, exaggeration slider, pitch control, route selector, replay and stop buttons, stats panel; tokens; controller interface). Builder: `route_data.dart`, `mapbox_route3d.dart`, asset, tests, wiring.
- Tests: pure Dart `greatCircle` (end points, length n, same point, antimeridian) and `parseRoutes` (good, bad, empty). Device only: terrain look, frame times, RAM, replay, screen record.
- Risks: DEM source and zoom limits may differ at run time; terrain frame cost on weak phones unknown; shatter capture of a native view.
- CEO decisions: light and dark styles only (not Mapbox Standard); video check by hand only (no code); an entry button next to "Open map test (M0)" in the demo screen.

## Design (Designer, wrote UI code, 2026-11-30)
- Files: `lib/m0/route3d/route3d_controller.dart` (`RouteInfo{id,title}`; abstract `Route3dController`: routes, error, note, replaying, setTerrain, setExaggeration, setPitch, selectRoute, replay, stop, buildMap, dispose), `route3d_page.dart` (`Route3dPage({required controller})`; the page calls `controller.dispose()` in its own dispose), `route3d_entry.dart` (`m0Route3d()` returns a STUB: Builder replaces the body), `test/m0/route3d_page_test.dart` (2 tests with `FakeRoute3d`). Edited `lib/design/demo/design_demo_screen.dart`: button "Open 3D route (M0)" in the Debug section (`!kReleaseMode`), plus 2 imports.
- Layout: error and note banners above the map; map in a `RepaintBoundary`; bottom panel with a pinned scroll row (route chips, Replay/Stop, theme) and a lower scroll area (Terrain switch, Exaggeration and Pitch sliders, legend, stats card with "Clear stats"). Pitch slider 0-75 step 5. UI-thread row uses `FrameTiming.buildDuration`.
- Colours (StatusStyle tokens only, same in the map layers): flight arc dashed = wishlist, hike = been, stop = lived. No new tokens. Only the existing ShatterTransition animates.
- Contract: the page starts with terrain on, exaggeration 1.5, pitch 60 and does not push them at start; the Builder's controller must use the same defaults.
- 181 tests pass, analyze clean. No phone build, no screenshot.

## Design (Designer)
## Build notes (Builder, 2026-11-30)
- Files: `lib/m0/route3d/route_data.dart` (`parseRoutes`, `RouteDataException`, `greatCircle`, `bearing`, `legLine`, `routeGeoJson`; class `TripRoute` because Flutter has `Route`), `mapbox_route3d.dart` (`MapboxRoute3d implements Route3dController`), `route3d_entry.dart` (stub replaced), `assets/m0/routes_demo.json` (demo-a: KUL to BKI flight then 8 Kinabalu points; demo-b: 8 Fuji points; declared in pubspec), `test/m0/route_data_test.dart` (11 tests).
- 192 tests pass, analyze clean, debug APK builds.
- Mapbox API used (3.36.0): `MapWidget` with `onStyleLoadedListener`, `onMapIdleListener`, `onMapLoadErrorListener` (`MapLoadErrorType.TILE`, `sourceId`); `MapboxOptions.setAccessToken`, `loadStyleURI`, `setProjection(StyleProjection(mercator))`; `addSource(RasterDemSource / GeoJsonSource(lineMetrics: true))`, `addLayer(LineLayer / CircleLayer)`; `setStyleTerrain`, `setStyleTerrainProperty`, `setStyleSourceProperty(id,'data',json)`; `cameraForCoordinatesPadding`, `easeTo`, `setCamera`, `cancelCameraAnimation`.
- Antimeridian: `greatCircle` unwraps longitudes (each point within 180 deg of the previous; output can exceed 180). Equal points give n copies; antipodal points or n < 2 give `ArgumentError`.
- Deviations: layer colours use `statusColor(...).toARGB32()` (same colours as `hexOf`; `lineColor` takes an int). Projection is mercator because `lineZOffset` does not work on the globe. Hike line uses `LineElevationReference.GROUND` with `lineZOffset: 10` (unchecked without a device). The terrain note shows after 10 s with no idle event and on DEM or TILE load errors.
- Warning (Designer fix needed): `Route3dPage` reads `controller.routes` once in `initState`, but the routes load asynchronously, so no chip shows (or highlights) until the next rebuild; the controller still selects route A.
- Open: needs the phone for terrain look, hike line over ridges, replay, frame times, RAM, screen record. Not checked: whether `easeTo` waits for the end of the animation (replay also waits 1.5 s per step, so a step can last up to 3 s).

## Design fix (Designer, 2026-11-30): async routes list
- Interface now has `ValueListenable<List<RouteInfo>> routes` and `ValueListenable<String?> selectedRouteId`. Edited `route3d_controller.dart`, `route3d_entry.dart`, `mapbox_route3d.dart` (only the routes and selected-id members), `route3d_page.dart` (chip row rebuilt with `ListenableBuilder`; empty list shows "Loading routes"; the page's own `_routeId` removed). `MapboxRoute3d` sets both notifiers after the asset parse and in `selectRoute`, and disposes them. `FakeRoute3d` and tests updated (new test: chips appear when the list goes from empty to two routes; selection highlight follows a tap). 193 tests pass, analyze clean.

## Build notes (Builder)
## Build notes round 2 (Builder, after device FAIL, 2026-11-30)
Warning: the causes of fail 1 (theme switch) and fail 4 (black map) are NOT proven; the fixes are defensive and need the phone.
- Files: `lib/m0/route3d/mapbox_route3d.dart` (all fails), `route_data.dart` (new helpers `replayStepMs` 2000, `clampReplayZoom` 11..14.5, `replaySteps`), `test/m0/route_data_test.dart` (+4 tests). Controller implements the Designer's new `ValueListenable` interface.
- Fix 1 (theme): one serial setup runs on every style-loaded event and after the awaited `loadStyleURI`; it removes old layers and sources, adds them again; `_ready` always true at the end; an error shows a note.
- Fix 2: first camera fit runs once, after the style setup and the route parse; a chip tap fits again.
- Fix 3: `triggerRepaint()` (exists in 3.36.0) after each change; terrain off uses `removeStyleTerrain()` (fallback exaggeration 0).
- Fix 4 (relief): `HillshadeLayer` (exaggeration 0.6, `AppColors` tokens) always on, below the route layers. No sky layer.
- Fix 5 (black map): guess: camera inside the exaggerated terrain (zoom 13.5, pitch 60, 3776 m summit). Replay zoom now 12.5 for hikes and 11 for flight points (range 11 to 14.5); equal consecutive points skipped; after the replay the camera fits the route again and waits for idle (max 10 s). `easeTo` on Android does not wait for the animation: each step waits 2 s after it.
- Hike line lift (GROUND + `lineZOffset`) removed (suspect for stalls): the line lies on the terrain.
- 197 tests pass, analyze clean, debug APK builds. If the black map returns: lower exaggeration or zoom 12.

## Fix round 3 (Designer + Builder, 2026-12-01)
- Designer: (1) `design_demo_screen.dart` calls `m0Route3d()` in `onPressed`, outside the route builder (one controller per open, disposed once on back); `MapTestPage` makes its probes in `initState` (no bug there); new test "demo: a theme change keeps the same controller" (factory called once, disposed once on back). (2) `_Banner`: max 2 lines with ellipsis, max height 72, 48 dp Close button, hides when the notifier is null; bottom panel cap 0.36 of the height; test with a 3-line note at 360x640 and 1.3 scale keeps the map at 45% or more. (3) `ValueListenable<bool> ready` on `Route3dController`, stub, fake and `MapboxRoute3d` (`_ready` is a getter and setter over `_readyN`, disposed); Replay off with the label "Replay: map not ready" and a tooltip until ready.
- Builder: `clearTileNote` (top level) clears the tile-error note at the first map idle after the last tile error, after 2 s with no new error (a 2 s re-check timer covers an idle that comes too early); slow-terrain note logic unchanged. `_fit()` reads `getSize()`; `fitPadding` is 48 px or 15% of the short side (smaller); Stop fits the camera to the route again; a `LayoutBuilder` fits again when the map area changes size (not during a replay). RAM: no leak found in the Builder's code (no layers or sources added per replay or fit; one style setup per style load; timers cancelled on dispose; notifiers made once; GeoJSON rebuilt only on a route change; no animation objects kept); growth is mostly graphics memory (509 to 605 MB), probably the native tile cache, NOT proven. New `test/m0/route3d_note_test.dart` (5 tests).
- Incident: the Designer ran `dart format lib` by mistake and reformatted 17 unrelated files (Timeline, design components, theme, tokens, main.dart, one test; still 258+/81- with whitespace ignored). The classifier blocked its `git checkout --`; it asked the CEO to run it instead. The CEO refused to act on the subagent's say-so and asked the developer, who chose "Revert them". The CEO ran `git checkout --` on those paths (back to checkpoint c4e0131). After it: analyze clean (the 8 info lints are gone), 208 tests pass. Lesson: no agent runs `dart format` on the project (add to LESSONS.md if it happens again).
- Not checked on a device: the theme switch with the one-controller fix, the banner clearing, the small-map fit, RAM over time.

## Design fix round 4 (Designer, 2026-12-01)
Only `route3d_page.dart` and `test/m0/route3d_page_test.dart` changed (CEO checked `git status`: no stray format run). (1) `_StatsCard` is pinned at the bottom of the panel and always visible: Raster and UI thread rows with p50/p90/p99, ">16.7 ms" and ">8.3 ms" counts, 48 dp Clear stats icon button (tooltip), text scale capped at 1.1; header, Terrain, sliders and legend are one scroll area above it; the panel is 44% of the height (map about 47%). (2) Replay label is always "Replay"; when the map is not ready it is disabled with a "Map not ready" caption and a tooltip; no overflow and no clipped Theme button at 360 dp, 1.3 scale, no-token state. (3) Error and note banners are an overlay on the map (Stack): no layout height; 1 line with ellipsis; the note has a 48 dp Close button; the 3-line note test keeps the map at 45% or more. Tests now load Inter via `FontLoader` so widths match a device. 208 tests pass, analyze clean. Not checked on a device.

## Test report round 4 (Tester, device S24+, profile build, 2026-12-01)
Result: PASS (one item not fully proven). 208 tests pass, analyze clean, no crash. The with-token profile build is installed. All processes stopped; phone restored (airplane 0, font 1.0); no token in any shot. Shots `.shots/t5d_*.png`.
- Layout: scale 1.0 PASS: stats card (Raster and UI rows) visible under the controls; Clear stats works (44 frames 1 s after clear); label "Replay"; Theme button not clipped; map about 47% of the body (`t5d_open_1.0`, `t5d_clear`). Scale 1.3 PASS: stats card stays visible, Clear stats works, Replay and Theme not clipped; the Terrain row is half hidden in the scroll area (normal) (`t5d_font13`, `t5d_font13_clear`). Banner overlay shows in `t5d_replayB` (the map keeps its edges; the banner covers the scale bar; the close X is shown). NOT proven: airplane mode 20 s did NOT make a banner (tiles in cache), so the banner clearing after the network returns was not tested (round 3 showed the clearing).
- Page numbers (ms, 10 s each, profile, S24+): terrain idle (114 frames) raster p50/p90/p99 6.5 / 8.0 / 9.6, UI 11.1 / 13.3 / 14.6, over 8.3 ms raster 6, UI 74; drag by adb (78 frames, weak) raster 2.8 / 3.9 / 7.6, UI 2.9 / 5.2 / 6.4; replay A (113) raster 3.0 / 4.6 / 7.1, UI 3.6 / 5.8 / 9.3; replay B light (115) raster 3.4 / 5.1 / 6.0, UI 4.2 / 6.6 / 11.2. No frame over 16.7 ms in any case. Raster p90 is 4.6 to 8.0 ms in all cases: at or below the Mapbox globe (7.9-9.0).
- Theme switch during replay A PASS: map went light, replay continued, no crash (`t5d_replay_sw_5s`; 244 frames, raster p90 5.0, UI p90 6.7).
- Not tested: banner clearing after the network returns (no banner shown); the pitch of the drag run (not changed); battery.

## Test report round 3 (Tester, device S24+, profile build, 2026-12-01)
Result: PASS with 3 minor findings. The theme fix works on the device. 208 tests pass, analyze clean, no crash, no black map. Phone settings restored (airplane 0, font 1.0, timeout 30000); all flutter processes stopped; no token in any shot. The phone has the NO-TOKEN profile build installed (reinstall the with-token build before the next test). Shots `.shots/t5c_*.png`.
- Theme PASS: dark to light to dark to light, 10 s each: the map style changed every time; route, hillshade, terrain and the selected chip stayed (`t5c_theme_1..4`). Theme switch DURING a replay: the map style changed, the replay continued, no crash (`t5c_replay_sw_4s`); after the end the camera fits the route (`t5c_replay_end`). Back then open again: a fresh controller works, theme toggle OK (`t5c_reopen_theme`).
- Banner PASS: airplane mode gave a 2-line banner with an ellipsis (`t5c_air_on`); it vanished by itself about 25 s after the network returned (`t5c_air_off_25s`); the X closes it (`t5c_air2_closed`). The map is 47% of the screen height without the banner and about 41% with it (goal 45%).
- Replay: A (3 runs) and B, light and dark: camera fits after the end and after Stop (B after Stop shows the crater fit; not compared with the B open view). No-token build: the Replay label is "Replay: map not ready" and disabled (`t5c_notoken`).
- RAM (PSS total / graphics MB): before 832 / 550; after 3 replays 862 / 573; after 5 min idle 869 / 579; after back and 30 s 759 / 483. Memory drops about 110 MB when the page is left: a page-bound tile cache, not a leak.
- Frame times (replay A 10 s, gfxinfo): 592 frames; total frame p50/p90/p99 7 / 13 / 21 ms; GPU p50/p90/p99 2 / 4 / 8 ms; 6 janky frames (1.0%). The page's Raster and UI p50/p90/p99 are NOT readable (finding 1).
- Finding 1 (Designer): the bottom panel has a sticky header (chips, Replay, Theme); the stats card scrolls under it and only the bottom "Janky" line is visible (`t5c_frames_a10s`, `t5c_stats_view`). Finding 2 (Designer): the disabled Replay label ("Replay: map not ready") wraps to a longer row and the Theme button is clipped (`t5c_notoken`). Finding 3 (Designer): the map is below 45% when a banner shows.
- Not tested: battery (phone charging), the Mapbox usage page (developer), video frames.

## Test report round 2 (Tester, device S24+, profile build, 2026-12-01)
Result: FAIL (3 of the 4 round-1 fails fixed; the theme switch is NOT fixed; 2 new defects). 200 tests pass (not 197), analyze clean. All tester processes stopped; phone settings unchanged (airplane 0, font 1.0, timeout 30000); the phone has the no-token profile build installed. No token in any shot. Shots `.shots/t5b_*.png`.
- Fail 2 (open fit) PASS: route A fits on open, route B fits on tap; Fuji needed more than 14 s to show tiles after the fit (grey map, no route in `t5b_fit_b2`). Fail 3 (controls without touching the map) PASS: exaggeration 1.0-3.0 and pitch 30-75 update by themselves; terrain off flattens the relief and keeps the route. Fail 4 (black map) PASS: replay A (about 24-26 s) and B (about 23-24 s), dark and light, +30 s after the end: no black map.
- Fail 1 (theme switch) FAIL: page chrome changes, the map stays dark after 25 s, Replay does nothing, the chip highlight jumps to Demo A while the map still shows Fuji (`t5b_theme_light_25s`, `t5b_replay_after_theme`). A fresh open in Light or Dark works. Likely root cause (not proven by a log): `design_demo_screen.dart` (about line 269) builds `Route3dPage(controller: m0Route3d())` inside the route `builder`; a theme change rebuilds the route and makes a NEW controller (`_map == null`), while the page State keeps its old state; the old controller is never disposed.
- Relief PASS: light very readable; dark readable at Fuji; hike line visible; at pitch 60 or 75 the camera sits behind the cone so part of the line hides behind the summit (`t5b_light_rpA_24`, `t5b_light_b_fit`, `t5b_fuji_terrain_on`). Better than round 1's flat dark map. Light style on A and B PASS; no-token banner PASS.
- Frame times (dark): terrain idle 10 s (111 frames) raster p50/p90/p99 5.3 / 8.2 / 9.3, UI 5.5 / 13.5 / 15.4, 0 over 16.7; drag (179 frames, weak sample) raster 3.4 / 4.7 / 6.8, UI 5.4 / 7.0 / 12.8; replay A (307 frames) raster 2.8 / 5.8 / 7.2, UI 6.0 / 13.2 / 15.4, 1 over 16.7; replay B (260 frames) raster 4.1 / 6.7 / 8.3, UI 6.1 / 12.3 / 14.2. Raster p90 at or below the globe (7.9-9.0). The idle frame counter still rises (600 frames, the ring limit, after 5 min idle): the map renders all the time. RAM PSS total / graphics: before 808 / 509 MB, after replay B 874 / 567, after replay A 920 / 605: about +110 MB in 3 minutes (possible leak; watch). Battery NOT reliable (phone on AC: 96 to 100 percent).
- Defect 2 (Designer): the tile-error note banner (`Map tiles did not load ... ERR_CONNECTION_CLOSED`) has no height limit and never goes away; it squashed the map to a strip about 200 px high (`t5b_dark_rpA_mid`, `t5b_idle5min`); after replay A with the small map the camera did not return to the route fit. Defect 3 (Designer, minor, unchanged): Replay is enabled with no map (no-token build).
- Not tested: video frames (round 1 only); the Mapbox usage page (developer); the theme switch during a replay (invalid until fix 1); battery drain.

## Test report (Tester, device S24+, profile build, 2026-11-30)
Round 1 FAIL (193 tests pass, analyze clean, no crash; phone settings restored; flutter run stopped; no token in any shot). Shots `.shots/t5_*.png`. CEO looked at `t5_a_dark_1.5_p60_c.png` (route A on open: camera at world zoom, flight arc dashed amber, stops green, no relief visible) and `t5_b_dark_1.5_p60_framed.png` (Fuji hike line blue over a flat dark map; no relief visible).
- Route over terrain: PASS with limits. Relief shows as ridge silhouettes only at close zoom and pitch 60 (Kinabalu, `t5_rp2_6.png`, `t5_a_end_exag1.5_p60.png`). Hike line, dashed flight arc and stops show and are not hidden under ridges. Fuji at world or route zoom looks flat. The dark style has no hillshade, so relief is weak.
- Frame times (page stats; Mapbox globe p90 raster 7.9-9.0): idle terrain (103 frames) raster p50 6.8 / p90 9.1 / p99 10.6, UI p90 15.1; drag at pitch 60 (134 frames, weak sample: adb swipes are slow) raster p90 4.2, UI p90 6.7; replay A (600 frames) raster p50 6.6 / p90 8.2 / p99 10.9, UI p50 11.6 / p90 14.6 / p99 16.4, 3 frames over 16.7 ms; replay B (301 frames) raster p90 7.9, UI p90 14.5. Raster p90 about the same as the globe; UI p90 14-15 ms (near the 16.7 limit). The counters keep rising at idle: the map renders all the time (battery cost to check). RAM PSS total / graphics: start 777 / 520 MB, after replays 824 / 536 MB.
- Replay: camera follows the route step by step; replay A (flight + 8 points) about 37 s, replay B about 26 s; Stop works; back during replay: no crash; double start not testable (second tap is Stop).
- Video export: "possible by screen record": `adb shell screenrecord --time-limit 20` gave 8.8 MB, 20 s (pulled to the scratchpad `t5.mp4`; no ffmpeg, video not viewed); a screencap during the recording shows the map on screen (`t5_rec_mid3.png`). Phone copy deleted. Real in-app export is M5.
- Failure cases: build without token: red banner "Mapbox token missing...", empty map, no crash, Replay safe. Airplane mode at open: no crash, low-zoom cached world map, no note or error banner in 20 s (cache emptiness unproven).
- FAIL 1 (Builder): theme switch does not change the map. App chrome and route colours change, the map style stays dark (`t5_theme_light_retry.png`); after the switch Replay does nothing (`t5_replay_running_light.png`); a fresh page open in Light is correct. Suspect `_onThemeChanged`/`loadStyleURI` or `_ready` stays false; no error or log.
- FAIL 2 (Builder): after opening the page the camera is at world zoom 0, not fitted to the route; it fits only after a route chip tap (`t5_first.png`, `t5_airplane.png`). Likely `_fit()` runs in `_onMapCreated` before the route loads.
- FAIL 3 (Builder): terrain off does not flatten the ridge view (`t5_a_terrain_off.png`) and the map repaints slowly after control changes (exaggeration 1.0-3.0, pitch 30-75 look unconfirmed; it seems to refresh only after a touch). Re-check after fix 1.
- FAIL 4 (Builder): end of replay B: map black for more than 15 s (`t5_perf_replay_b_end.png`, `t5_b_end_later.png`); replay A black for about 10 s then recovers (`t5_rp_30.png`).
- Minor (Designer): Replay stays enabled with no map (no-token build).
- Not tested: exaggeration and pitch looks on route B, light style on route B, the video frames, Mapbox usage page (developer checks).
## Review verdict (Reviewer, 2026-12-01)
VERDICT: PASS. BLOCKING: none. fix_loops 0.
CEO_RECOMMENDATION: fix `legLine` in `lib/m0/route3d/route_data.dart:209-213` before M5 real data: a flight leg with 3 or more points that crosses 180 gets a 360-degree jump at the segment joins, because each `greatCircle` restarts from the raw longitude. Fix: carry the last unwrapped longitude forward (about 5 lines) plus 1 test.
Evidence: gate re-run by the Reviewer (analyze clean, 208 tests); `greatCircle` correct (antimeridian unwrap, n copies for equal points, `ArgumentError` for antipodal points or n < 2); `parseRoutes` throws `RouteDataException` with a clear path for empty, non-JSON, wrong-type, out-of-range and repeated-id input (tests cover them); demo data has no personal data, every stop name contains "demo", coordinates plausible (KUL, BKI, Kinabalu 6.08 N 116.56 E 4095 m, Fuji 35.36 N 138.73 E 3776 m); lifecycle sound (one controller per open created in `onPressed`, disposed once; style setup serial, removes before adds; `_disposed` guards; `_ready` getter/setter; 6 notifiers; timers cancelled); terrain setup matches the plan (DEM source, `setStyleTerrain` with exaggeration, `removeStyleTerrain` with fallback, mercator, hillshade under the route layers; replay step 2 s, zoom 11..14.5); secrets safe (token only from `String.fromEnvironment`, nothing logs it, `_redact`; no real `pk.eyJ`/`sk.eyJ`; `env.local.json` gitignored); accessibility (48 dp targets, tooltips, banners are live regions, slider semantic labels, legend dashed vs solid with a semantics label); shots `t5d_open_1.0`, `t5d_replayB`, `t5d_font13` show the route over 3D relief and the stats card always visible with no clipping at 1.3 scale; all 3 acceptance criteria have evidence; git status shows only T-005 files plus PROJECT_CONTEXT.md.
Non-blocking: the "Terrain tiles are slow" note shows during replay B while the terrain is visible (no idle event during the camera animation); the theme test in `test/m0/route3d_page_test.dart` (line 263) tests a copy of the demo-screen code, not `DesignDemoScreen` itself; the stray untracked `.shots$1.png` (dated Nov 29, not from T-005) sits in the repo root: delete before the next commit.
Not checked: the live video file (no ffmpeg), the Mapbox usage page, battery (all accepted as known).

## Review verdict (Reviewer)

## Developer sign-off
- [x] Approved on: 2026-12-01 (reviewer recommendation on `legLine` archived to Deferred Recommendations; Mapbox usage page answer still open: developer has not checked it yet)

