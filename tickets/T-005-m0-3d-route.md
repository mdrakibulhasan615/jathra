---
id: T-005
title: m0-3d-route
status: BLOCKED
milestone: MVP
complexity: high
tdd: false
ui: true
designer_codes: true
depends_on: [T-003]
completed:
fix_loops: 0
---

# T-005 m0-3d-route

## Goal
Show a trip route with 3D terrain on the chosen provider. Use made-up route points. Arcs or points only (TRIP-05). Measure speed on the Android phone.
Spec: PLAN_OVERVIEW.md. Context: PROJECT_CONTEXT.md.

## Acceptance criteria
- [ ] A route shows over 3D terrain.
- [ ] Frame rate result is written down.
- [ ] Video export is checked or marked not possible, with reason.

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
## Review verdict (Reviewer)

## Developer sign-off
- [ ] Approved on:

