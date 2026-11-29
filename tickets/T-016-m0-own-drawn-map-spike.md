---
id: T-016
title: m0-own-drawn-map-spike
status: CANCELLED
milestone: MVP
complexity: high
tdd: false
ui: true
designer_codes: true
depends_on: [T-003, T-004]
completed:
fix_loops: 0
---

# T-016 m0-own-drawn-map-spike
❌ CANCELLED 2026-11-29 by the developer. Reason: the own-drawn map is not accurate enough, and a more accurate one needs a lot of work and storage. Code deleted (`lib/m0_own/`, `test/m0_own/`, debug button). It was never committed, so it cannot be restored. Project state is the git tag `checkpoint-mapbox-m0` plus the later T-003 DONE marks.
Round 1 device result before cancel: raster p90 12-13 ms (Mapbox 7.9-9.0), UI thread p90 22-23 ms, horizon fill bug on the globe. See the Test report.

## Goal
Test a hybrid map plan. Flutter draws the world map itself (flat and globe) from our own shapes. A map SDK (Mapbox, D16) is used later only where a real basemap or terrain is needed (mountain pages, trip routes, 3D route).
Spike in M0: prove the own-drawn map works on the S24+ and compare it with the Mapbox numbers from T-003.
Developer request (2026-11-29): "try the hybrid thing, but keep a check point so we can swap back fast".

## Rollback
- Git tag `checkpoint-mapbox-m0` (commit `dddf72d`) holds the Mapbox-based state before this spike.
- All spike code goes in `lib/m0_own/` and `test/m0_own/`. Do not change `lib/m0/`, the Mapbox or MapLibre probes, or `pubspec.yaml` packages. To swap back: delete these two folders and the one debug button (or `git checkout checkpoint-mapbox-m0`).

## Acceptance criteria
- [ ] Flat world map draws Natural Earth countries (`assets/m0/ne_110m_admin_0_countries.geojson`) with pan and zoom.
- [ ] Globe view (orthographic projection) rotates by drag, with the same data.
- [ ] Tap a country: status cycles (unmarked, been, lived, wishlist) with T-002 status colours, icon or hatch so colour is not alone (GEO-02). Light and dark.
- [ ] Malaysia districts (T-004 data) draw and colour when zoomed in on Malaysia, with tap on a district.
- [ ] Frame times measured on the S24+ with the same scenarios as T-003 (globe idle, globe drag, flat pan, 10 taps) and written next to the Mapbox numbers. Pass line: p90 raster at or below 8 ms.
- [ ] Theme switch (glass-shatter) works over the map.
- [ ] Written result: keep hybrid / keep Mapbox only, with reasons. Includes what the own-drawn map cannot do.

## Plan (Planner)
All code in `lib/m0_own/`, tests in `test/m0_own/`. Only edit outside: one debug button next to "Open map test (M0)" in `lib/design/demo/design_demo_screen.dart`. No change to `lib/m0/` or pubspec packages.
- Projection: flat = equirectangular; globe = orthographic (camera lon/lat/zoom, lat clamp +-85, flat zoom 1-40, globe 1-8). Back-face cull; horizon clip by slerp to the rim (spike shortcut: straight line between rim points). Split rings at the antimeridian (NE 110m is mostly cut already; check). Draw wrapped copies on flat.
- Drawing: `Canvas.drawPath` with cached Paths (not drawVertices: few vertices, holes free). Flat: Paths in world units drawn with a canvas transform, rebuilt only when the LOD level changes (zoom <4 tol 0.5 deg; 4-10 tol 0.1; above raw). Globe: rebuild per frame with bbox cull + LOD (about 5-10k points). Fallback only if raster p90 > 8 ms: `drawPicture` while dragging. `RepaintBoundary`, cached Paints.
- Gestures: one scale detector (pan/rotate by focal delta, pinch zoom about the focal point); tap = unproject, then hit test (districts first if visible), bbox pre-check, `pointInPolygon` from `lib/geo`.
- Paint: fill `statusColor` at 0.6 opacity; hatch / dots via clipPath for marked countries only; icon at largest-ring centroid if screen bbox > 24 px (T-002 tokens, `StatusStyle`).
- Data: own parse of the raw geojson asset (reuse `iso3Of`, not `loadCountries`). Districts: `assets/geo/MYS_adm2.v20261102.json.gz` via `decodeAreas`, loaded lazily at zoom >= 5 with the view centre in the Malaysia bbox (CITY-06).
- Shatter: `ShatterTransition` uses `RepaintBoundary.toImage`, so a Flutter-drawn map should work (a native view does not appear). To verify.
- Measure: page timing as `map_test_page` (`FrameStats`, window 600) plus a UI-thread row; same 4 scenarios; profile build on S24+; compare Mapbox p90 7.9-9.0 ms. Pass: p90 raster <= 8 ms.
- Tests (pure Dart): project/unproject round trip, back face null, horizon clip radius, antimeridian split, hit test (Malaysia, France, hole, ocean), LOD, pattern selection.
- Files: `projection`, `country_data`, `lod`, `map_painter`, `own_map_view`, `own_map_page` (.dart).
- Risks: globe UI-thread cost at raw LOD; concave rings across the horizon may fill wrong; Antarctica/poles in ortho; 110m countries look coarser than the 159 district shapes; no labels, basemap, terrain or 3D (so Mapbox stays for mountain and trip pages). Equirectangular looks stretched at city zoom.
- CEO decisions: Q1 equirectangular is OK for the spike. Q2 110m only (50m later if needed). Q3 the existing button is in `design_demo_screen.dart`: add a second button beside it.
- Split of work (designer_codes true): Designer writes the page, paint styles (fill, hatch, dots, icon, outline) and layout as functions on already-projected paths. Builder writes projection, clipping, LOD, data, gestures, hit test and wires them in.
## Design (Designer, wrote UI code)
- Files: `lib/m0_own/own_map_controller.dart` (`OwnMapController`: setGlobe, setStatus, onCountryTap, build, dispose, plus `error` ValueListenable), `own_map_page.dart` (`OwnMapPage(controller)`: pinned Globe/Flat/theme row, hint, legend with icons, Last tap, stats with two rows Raster and UI thread with p50/p90/p99 and counts over 16.7/8.3 ms, "Clear stats", error banner, map slot in `RepaintBoundary`), `paint_styles.dart` (`paintCountry(canvas, path, status, brightness, {iconBounds})`, `patternFor(status)`, cached paints), `own_map_factory.dart` (`ownMapController()` returns a STUB; Builder replaces it), `test/m0_own/own_map_test.dart`. Edited `design_demo_screen.dart`: button "Open own map (M0)" when `!kReleaseMode`.
- Paint: fill statusColor 0.6; unmarked neutral at 0.25, no pattern; thin outline; lived hatch 6 px; wishlist dots r 1.5 on 6 px grid (clipped); icon only when both sides > 24 px. Hatch, dots and icon use black ink in dark mode and white ink in light mode (status colour alone has low contrast on its own fill). No new tokens.
- 144 tests pass, analyze clean. Not checked: hatch on a device, icon fit on very small countries, paint speed with many countries.

## Design (Designer)
## Build notes (Builder)
- Files in `lib/m0_own/`: `projection.dart` (Camera, flat and globe projection, horizon clip, antimeridian split), `lod.dart` (Douglas-Peucker, zoom levels, cache), `country_data.dart` (GeoJSON parse off the UI thread, lazy districts, hit test with bbox pre-check), `map_painter.dart` (flat: cached Paths + wrapped copies; globe: rebuilt per frame with back-face cull + LOD), `own_map_view.dart` (real controller, one scale gesture, tap hit test, districts first, no event on ocean), `own_map_factory.dart` (stub replaced). Tests: `own_map_logic_test.dart`, `own_map_view_test.dart`.
- 156 tests pass (13 new), analyze clean.
- Deviations: `paintCountry` draws hatch and dots only inside the visible area (else one zoomed country needs about 500k dot draws). Round-trip test skips points exactly on the globe rim (error about 1.1e-6 deg). A district tap sends the district area id through `onCountryTap`.
- Shortcuts (commented in code): horizon uses a straight line between rim points (big countries can fill short); globe pinch zoom approximate; RUS, ATA, FJI never culled; pole rings unchanged.
- Risk: on the dev machine (JIT test run) one globe frame takes about 43 ms of UI-thread time and one flat frame about 7 ms. Phone numbers not measured.

## Test report (Tester)
Round 1 INCOMPLETE (phone lost USB link mid-test; dark theme only; 156 tests pass, analyze clean, profile run OK). Shots `.shots/t16_*.png`.
- OK on device: flat map draws all countries; globe draws and rotates by drag, rim looks right; India tap cycle works (check; hatch + house; dots + star; back to unmarked); Russia colours whole on flat.
- BUG (Builder): on the globe Russia's west edge is cut by a straight vertical line well inside the globe (horizon fill-short); black wedges on Europe near the left rim.
- Frame times (rolling, dark): raster p50 9-10.6 ms, p90 12-13, p99 13; UI thread p50 18.6, p90 22-23, over 16.7 ms on about 60% of frames. Globe idle raster p90 12.1, UI p90 22.9. Flat idle raster p90 11.8, UI p90 23. Mapbox page p90 raster 7.9-9.0. Pass line (p90 raster <= 8 ms) MISSED.
- Suspect: the idle frame count keeps growing (page stats `setState` loop), so idle is measured as busy (page redraw also repaints the map).
- Not done: ocean tap, Malaysia, Indonesia, Fiji, Antarctica, light theme, glass-shatter over the map, districts (zoom >= 5), clean 10 s scenarios, gfxinfo, meminfo, load times. Pinch cannot be scripted with adb.

## Review verdict (Reviewer)
<!-- VERDICT: PASS | NEEDS_FIXES -->
<!-- BLOCKING: ... -->
<!-- CEO_RECOMMENDATION (optional): ... -->

## Developer sign-off
- [ ] Approved on:
