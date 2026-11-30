---
id: T-004
title: m0-areas-and-rough-shapes
status: DONE
milestone: MVP
complexity: high
tdd: true
ui: true
designer_codes: true
depends_on: [T-003]
completed: 2026-11-30
fix_loops: 0
---

# T-004 m0-areas-and-rough-shapes
✅ DONE 2026-11-30

## Goal
Load Malaysia area shapes (geoBoundaries ADM2) per country (CITY-06). Colour areas. Make rough Voronoi shapes for one small country with no data (D7). Use stable area IDs (CITY-08). Record source, version and licence.
Spec: PLAN_OVERVIEW.md. Context: PROJECT_CONTEXT.md.

## Acceptance criteria
- [x] Malaysia areas show and colour correctly.
- [x] Rough shapes lie in the correct part of the test country.
- [x] Import script is repeatable and records source and licence.
- [x] Area load time is measured and written down.

## Plan (Planner)
Part A now (data, no map). Part B after T-003 (draw and colour on map).
- Scripts (node, no deps): `tool/geo/fetch_adm2.mjs` (geoBoundaries ADM2 MYS, simplify, stable IDs, `SOURCES.json`, fails if licence is not CC BY 4.0), `tool/geo/fetch_geonames.mjs`. Raw downloads go to git-ignored `tool/geo/raw/`. Never run code from there.
- Dart `lib/geo/`: geo_types, area_codec, voronoi, clip, area_id, polygon_math. No new package. Asset `assets/geo/MYS_adm2.v<ver>.json.gz` + `SOURCES.json`. Bundle MYS only in M0. Later: per-country download on demand (CITY-06).
- IDs: `MYS-ADM2-<shapeID>`; Voronoi `XXX-VOR-<geonameid>`. Never use index or name. `legacy_ids` map for changed IDs (CITY-08). If shapeID is not stable across releases, hash name + rounded centroid.
- Voronoi: half-plane clipping, O(n^2), fine under 300 sites. `shortcut: O(n^2), use Fortune if over 1000 points`. CEO decision: clip the (maybe concave) country polygon against each convex cell with Sutherland-Hodgman. No package.
- Test country (CEO decision): Brunei (BRN), its real ADM2 ignored to simulate "no data". Cells approximate=true.
- Tests first: polygon area, point-in-polygon, Voronoi (1 site, 2 sites, collinear, duplicates), cells inside country, area sum within 0.5% (fixture) / 1% (BRN), no overlap, site in own cell, ID stability (shuffle, add site), codec round trip and bad file, licence guard, load time measure (budget under 500 ms on S24+), known city sits in its cell.
- Network (needs developer OK): geoboundaries.org API for MYS ADM2 and BRN ADM0 and their download URLs (github raw), `download.geonames.org/export/dump/BN.zip` (or cities1000). Free, no account.
- Edge cases: islands (Sabah, Sarawak, Labuan), holes, self-intersection after simplify, duplicate names, coastal sites outside polygon (drop, count), tiny cells (keep, report).
- Part B: MapLayer with GeoJSON fill + line; colour by status tokens; pattern/icon so colour is not alone (GEO-02); tap picks area ID; info sheet with "approximate" note and credits; measure draw time and tap latency.
- Not checked: all sizes are estimates. shapeID stability and Malaysia licence not checked.
## Plan Part B (Planner, 2026-11-30): areas on the flat MapLibre map (D17)
Verified in the maplibre 0.4.0 package source: `GeoJsonSource.data`, `style.sources.add/remove`, `style.layers.add(layer, belowLayerId:)`, `FillStyleLayer.pattern`, `LineStyleLayer.dasharray`, `style.addImage / addImageFromUiImage`. Not run on a device.
- NEW `lib/m0/area_layer.dart` (pure Dart): `areasToGeoJson(AreaSet)` (one FeatureCollection; properties id, name, approximate, iso3; MultiPolygon, rings closed, holes kept), `loadAreaSet(asset)` (rootBundle, `decodeAreas`, cache per asset), area colour expression (reuse `fillColorExpression` and `fillOpacityExpression` with an optional `key` param, `'id'`), `areaCredit` text.
- CHANGE `lib/m0/maplibre_probe.dart`: `showAreas(String? iso3)` (null = Country view): source `areas-<iso3>` + fill, hatch (filter approximate), line (solid) + dashed line (approximate). Hide `countries-fill` while areas show. New `Stream<String> onAreaTap` on the MapLibre probe only; `MapProbe` and the Mapbox probe unchanged. Re-apply `showAreas` in `_onStyleLoaded` (theme change removes layers).
- CHANGE `lib/m0/map_test_page.dart`: "Country | Areas" switch and Malaysia/Brunei chooser, only when MapLibre. Area taps use the same cycle/status map (ids MYS-H-... and BRN-VOR-... cannot clash with ISO3). Chip "Approximate shape" for rough cells. Credit info text.
- Load only on the switch (CITY-06). No zoom auto-load in M0. Drop the string and `sources.remove` on switch back.
- Approximate cue (GEO-02): hatch tile (32 px) via `PictureRecorder` + `addImageFromUiImage('hatch-<brightness>')`, dashed outline; fallback if hatch fails on device: dashed line + chip.
- Measure on S24+: `loadAreaSet`, `areasToGeoJson`, `sources.add` until first idle frame, budget 500 ms total (show numbers on the page); raster p90 in Country and Areas view (Malaysia, Brunei).
- Tests: pure Dart `test/m0/area_layer_test.dart` (fixture GeoJSON ring closed, holes, flag, ids; real assets 159 and 297 unique ids; expression key `'id'`, sorted ids; Brunei all approximate, Malaysia none). Device: area tap, hatch renders, load time, frame times, theme switch while areas show.
- Split (designer_codes true): Designer: switch + chooser UI, legend with hatch swatch, hatch tile painter, credit info sheet, "Approximate shape" chip (tokens, AppButton, 48 dp, labels). Builder: `area_layer.dart`, probe layers, tap stream, expressions, cycle, loading, measurement, tests.
- Risks: fill-pattern on Android native 0.4.0 unproven; small Brunei cells at low zoom (test at zoom 9+, add a zoom note); marks are page state (a provider switch loses them, accepted for M0); country marks and area marks are separate sets (M1 derives country status from areas); `GeoJsonData` from a string constructor name unchecked; frame cost of 30k vertices with 159-id expression unchecked.
- CEO decisions: M0 uses the Country/Areas switch only (no zoom trigger). "simplified" credit wording after the legal check. The `legacy_ids` auto-fill (Part A review) is decided at the Part B check-in.

## Failing tests (Tester, Part A)
- Files: `test/geo/` polygon_math, voronoi, area_codec, fetch_adm2_licence tests, geo_fixtures.dart; `test/fixtures/geo/licence_ok.json`, `licence_bad.json`. Fixture country: concave L shape, area 75.
- Assumed API (barrel `package:summit_tracker/geo/geo.dart`): `Pt(x=lng,y=lat)`, `Ring`, `Polygon{outer,holes}`, `Site(id,pos)`, `Area{id,name,polygons,approximate}`, `AreaSet{source,version,licence,areas,legacyIds}.resolve(id)`, `polygonArea`, `pointInPolygon`, `clipRing(subject, convexClip)`, `voronoiAreas(sites, country)` (cell id = site id, approximate true, same-position sites give one cell), `shapeAreaId('MYS','abc')` = `MYS-ADM2-abc`, `voronoiSiteId('BRN',n)` = `BRN-VOR-n`, `areaId(iso3,name,centroid)` hash fallback, `encodeAreas`/`decodeAreas` (gzip JSON, int `version`, `AreaFormatException`).
- Script guard: `node tool/geo/fetch_adm2.mjs --check-licence <file>` exits 0 for CC BY 4.0, else non-zero with "licen" on stderr. Key `boundaryLicense`.
- Not yet tested: load time, known city in its cell, BRN 1% check, network scripts.

## Build notes (Builder, Part A, round 1)
Warning: BLOCKED on licence. geoBoundaries Malaysia ADM2 licence is "Creative Commons Attribution 3.0", not CC BY 4.0. Brunei ADM0 is "Public Domain". The script stopped before the geometry download. Developer must decide: accept CC BY 3.0 with credit, use another source, or stop.
- Done: `lib/geo/` (7 files), `tool/geo/` (common.mjs, fetch_adm2.mjs, fetch_geonames.mjs). 84 tests pass, analyze clean.
- Deviations: area IDs use hash `MYS-H-<fnv>` (name + rounded centroid), because geoBoundaries shapeIDs contain build digits. Same hash in JS and Dart. Licence guard also accepts "Public Domain". Added `voronoiAreasIn(sites, parts)` (Brunei has 2 parts; drops outside sites). `Site` has optional `name`.
- Not done: assets, SOURCES.json, pubspec change, load-time and Brunei tests.
- Known risk: Sutherland-Hodgman can leave zero-width bridge edges on concave cells (hairlines in Part B).

## Build notes (Builder, Part A, round 2)
- Licence CC BY 3.0 accepted (D15). Guard accepts CC BY 4.0, CC BY 3.0, Public Domain. Rejects NC, ND, SA.
- Malaysia: 159 districts in source (API `admUnitCount` says 160; both recorded in SOURCES.json). Asset `assets/geo/MYS_adm2.v20261102.json.gz` 199,181 bytes, 30,508 vertices, 4 tiny rings dropped. Desktop decode 6-11 ms.
- Brunei: 297 cells from 300 GeoNames sites. `BRN_vor.v20261102.json.gz` 15,073 bytes. Tool `tool/geo/gen_brn_voronoi.dart`.
- Hairline fix: `clipRings` in `lib/geo/clip.dart` splits rings at each cut, no bridge edges. Shortcut: falls back to bridged ring if a vertex lies exactly on a cut line.
- Bandar Seri Begawan and 8 coastal sites lie outside the coarse outline; generator moves them about 11 m inside. Capital test checks nearest cell is its own, under 1 km.
- IDs `MYS-H-<hash>` (name + centroid); shapeIDs carry the build ID.
- 92 tests pass, analyze clean. Not checked: 500 ms load budget on S24+. Nothing committed.

## Build notes (Builder, Part A, change request: natural edges)
Developer asked: rough cells follow the real coast/border outline; inland borders look natural.
- New `lib/geo/natural_edges.dart`: `naturalAreasIn(sites, country)` builds straight Voronoi cells, then bends them with one smooth fixed warp (0 on outline and at every site; Lipschitz 0.88 so cells cannot cross). Shared edges cut identically from both sides. Deterministic (two generator runs give the same sha256).
- `fetch_adm2.mjs` new optional TOL arg; SOURCES.json records `simplifyTolerance`. BRN ADM0 rebuilt with TOL 0 (753 vertices, one approved download). `BRN_vor` regenerated: 79,871 bytes, 297 cells, same ids, `assetSha256` now recorded.
- Tests: `natural_edges_test.dart` (19) and 4 new BRN asset tests. 135 tests pass, analyze clean. Preview `.shots/brn_cells.svg`.
- Limits: the source outline itself has only 758 vertices (Wikimedia blank map), so 9 coastal sites (incl. Bandar Seri Begawan) still move about 11 m inside. Waves are mild (about 5% of edge length); `_gain` (max 0.17) raises them. Finer coast needs gbHumanitarian or another source (developer approval).
- Not checked: preview on phone, load time of the 80 KB asset on phone.

## Design Part B (Designer, wrote UI code)
- Files: `lib/m0/map_test_page.dart` (edited), `area_view_controller.dart` (`AreaViewController`: `showAreas(String?)`, `setAreaStatus(String id, Status)` (added), `Stream<AreaTap> onAreaTap`, `ValueListenable<AreaLoadStats?> loadStats`; `AreaTap(id, name, approximate)`; `AreaLoadStats`), `hatch_tile.dart` (`buildHatchTile(Brightness)`, 32 px, outlineStrong), `area_credit.dart` (`areaCredit`), `test/m0/area_ui_test.dart`.
- Page: `MapTestPage(areas: AreaViewController?)`. Mapbox selected: disabled "Areas: MapLibre only". MapLibre: "Country | Areas" switch and "Malaysia | Brunei" chooser; "Areas" calls `showAreas('MYS')`. Info button (48 dp, tooltip "Data credits") opens a credit sheet. Stats card line "Area load: X ms, GeoJSON Y ms, add Z ms, N shapes" ("waiting" until stats). "Last tap" shows the area name and status; chip "Approximate shape" (texture icon) only for approximate. Legend chip "Approximate" with hatch swatch in Areas mode.
- Layout: at 360x640 and 1.3 text scale the pinned row overflowed the 50% cap by 12 px with MapLibre selected; wrapped in a scroll view limited to 35% of screen height. Areas controls then sit in the scrolling part (user scrolls to reach them).
- 35 tests in test/m0 pass. Not checked: screenshots. `flutter analyze` showed 5 info lints in Builder files (`mapbox_probe.dart` 123 and 125, `maplibre_probe.dart` 23, 2 more). One full-run failure outside this ticket: `timeline_test.dart` "large file ... main isolate does not freeze" 139 ms vs 100 ms limit (timing check; machine under load?). CEO to re-run it alone.

## Design (Designer)
## Build notes (Builder)
## Build notes Part B (Builder, 2026-11-30)
- NEW `lib/m0/area_layer.dart`: `areaAssets`, `areasToGeoJson`, `loadAreaSet` (cache per asset; a failed load is not cached; rings under 3 points dropped; iso3 from the id prefix). `country_layer.dart`: `fillColorExpression(..., {key = 'iso3'})`, `fillOpacityExpression(s, [opacity, key = 'iso3'])`.
- `maplibre_probe.dart`: new class `MapLibreAreas implements AreaViewController`; `MapLibreProbe({areas})` attaches it in `_onStyleLoaded`, detaches in `dispose`. Source `areas-<iso3>`; layers `areas-fill`, `areas-hatch`, `areas-line`, `areas-dash`. `m0_probes.dart` has `m0Areas`; `design_demo_screen.dart` passes `areas: m0Areas`. 5 info lints fixed.
- API used (maplibre 0.4.0): `GeoJsonSource.data`, `GeoJsonData.text(String)`, `style.sources.add/remove`, `style.layers.add/remove`, `StyleLayer.visible`, `FillStyleLayer(pattern:, filter:, onClick:)`, `LineStyleLayer(dasharray:)`, `style.addImageFromUiImage(id:, image:)` (`hatch-light`, `hatch-dark`). If the hatch image fails: dashed outline only, `debugPrint`, `hatchAvailable = false` (a pattern that loads but does not show cannot be detected).
- Deviations: area logic is in a separate class, not on `MapLibreProbe`; a provider switch clears the area marks. `addMs` stops when the add calls return, not at the first idle frame (`shortcut:` comment). Asset tests read the files directly (`rootBundle.load` waits until the 30 s test timeout under the test binding); a test checks that pubspec declares both assets.
- 160 tests pass (the timeline timing test too, so the earlier 139 ms was load), analyze clean, debug APK builds. Assets: MYS 199,181 bytes, BRN 79,871 bytes. `graphify update` not run by the Builder (CEO runs it).
- Needs a device: area tap events, hatch and dash show, hatch tile clear at pixelRatio 1, theme switch while areas show, 500 ms load budget, raster p90.

## Test report Part B (Tester, device S24+, profile build, 2026-11-30)
Round 1 PASS with 2 issues (160 tests, analyze clean, phone settings restored, flutter run stopped). Shots `.shots/t4b_*.png`. CEO looked at `t4b_28_brn9.png` and `t4b_13_layout.png`.
- Malaysia: 159 districts, solid outlines, no hatch, clean (no gaps or spikes, islands present). Tap cycle works (Lipis, Machang, Kanowit, Miri, Marudi); name and status right; colours readable in light and dark; no "Approximate shape" chip.
- Brunei: 297 cells with a clear hatch and dashed outline at about zoom 9, in light and dark, also on marked cells; chip shows; tiny-cell taps pick the cell under the finger (3 checks); Keriam cycles.
- Theme switch: areas, marks and hatch return in both countries; Country view restores the country fill; Mapbox and back: no crash (camera and area marks reset, known). Credit sheet shows geoBoundaries, GeoNames and Natural Earth text. Font scale 1.3: readable, no overflow. Airplane mode: areas, basemap and taps work.
- Numbers (cold, light): Malaysia 17 + 33 + 139 = 189 ms; Brunei 3 + 12 + 55 = 70 ms (budget 500 ms: PASS). Warm: Malaysia 0 + 59 + 114; Brunei 0 + 11 + 61 ms. Raster p50/p90/p99 over 10 s pan: Country 3.8/4.8/6.5; Malaysia areas 4.0/5.2/7.4; Brunei zoom 9 3.9/5.5/8.3 ms (T-017 flat pan p90 4.6; areas add about 0.4-0.7 ms). No jank over 16.7 ms.
- Issue 1 (Designer, blocking for a good UX): the control panel scroll area collapses to about one row (70 px at 1.0 scale, 85 px at 1.3) once the stats card grows with the "Area load" and "Last tap" lines; Country/Areas and Malaysia/Brunei sit out of sight. Fix: minimum height for the scroll area, or move the stats card into the scroll area.
- Issue 2 (cosmetic, CEO): Brunei cells go a little past the basemap coast (north, west border): the geoBoundaries outline differs from the 50m basemap. Malaysia district coasts differ a little from the basemap coast. A few Brunei cells are thin fan-shaped slivers near the centre (CEO saw the slivers in `t4b_28_brn9.png`).
- Not tested: areas on Mapbox (MapLibre only by design); pinch (double-tap used); dark frame times; cold load measured once per country.

## Design fix Part B (Designer, after device test)
- `map_test_page.dart`: the Country/Areas switch and Malaysia/Brunei chooser are now the first items of the pinned block, above the provider row. Pinned block cap max(50% of height - 120, 25% of height), scrolls inside it; the scroll area below keeps at least 120 dp; map height and 50% panel cap unchanged. The pinned block scrolls back to the top after a provider change. Trade-off: at 1.3 text scale with MapLibre selected the provider row needs a scroll.
- New test in `test/m0/area_ui_test.dart` (long stats, 360x640, 1.3 scale: all four controls stay between the map and the screen bottom). 46 tests in test/m0 pass, analyze clean. Not checked on a device.

## Test report Part B, round 2 (Tester: layout re-check)
PARTIAL: layout PASS; the phone disconnected before the frame-time re-measure. 161 tests pass, analyze clean. Shots `.shots/t4c_01..07`.
- Mapbox selected: "Areas: MapLibre only" button shows. MapLibre, 1.0 scale, dark: the Country/Areas switch, the Malaysia/Brunei chooser, the provider row and the Flat/Theme row all show without scrolling; after a swipe the stats card shows "Area load" and "Last tap". Map size unchanged. Light, 1.3 scale, Brunei: switch, chooser and provider row show; the Flat/Theme row is cut at the bottom of the pinned block (known trade-off); the stats card scrolls into view.
- Not measured after the fix: pan frame times (a layout change does not touch map drawing; earlier numbers Malaysia p90 5.2 ms, Brunei p90 5.5 ms stand).
- Phone state unconfirmed: font scale may still be 1.3 (developer to check Settings, Display, Font size = default). Airplane mode was never turned on. flutter run is stopped.

## Test report (Tester)
Part A PASS. 92 tests, analyze clean, debug APK builds (182.4 MB; geo assets 216 KB). Licence guard: CC BY 4.0 ok, 3.0 ok, NC rejected. SOURCES.json sha256 matches for MYS_adm2, BRN_adm0, BRN_sites. Scratch checks: MYS 159 areas, unique ids, 271 valid rings, none zero area; BRN 297 unique cells, area sum error 0.00014%, 2000 random points each in exactly one cell. Git ignores `tool/geo/raw/` and `env.local.json`.
- Minor gap: `BRN_vor.v20261102.json.gz` has no `assetSha256` in SOURCES.json.
- Not measured: load time on the phone (phone not connected). Desktop 6-7 ms. Network scripts not re-run.
## Review verdict (Reviewer)
Part A: VERDICT: PASS. BLOCKING: none.
CEO_RECOMMENDATION: make `fetch_adm2.mjs` compare each new import with the last asset (name + nearest centroid) and write old-to-new pairs into `legacy_ids` automatically. The 3-decimal centroid hash changes after almost any upstream edit, so CITY-08 needs this across releases. About 40 lines plus 1 test. Decide at the Part B check-in.
Minor: `common.mjs:30` checks MAX_BYTES after the full body is in memory (check Content-Length or count the stream). `fetch_geonames.mjs:58` puts `fetchDate` in the asset (sha changes each rerun). `BRN_vor` has no `assetSha256`. `.gitignore` geo block is doubled. MYS credit says "geoBoundaries" twice; add "simplified" before the legal check.
Not checked: rerun gives same sha256; JS `fnv1a` equals Dart `areaId` (no test); S24+ load time.

## Developer change request at DEV_CHECKIN (2026-11-30) = Part C
The developer did NOT approve yet. Words: "some parts of the area around the edges of the country around the coast goes outside the actual maplibre map, on the edges of the country follow the exact shape in maplibre, only inside the country use the estimations, also make sure to fill the entire country, dont leave any parts empty, when users mark the whole world i dont want empty gaps even though every country and city is marked."
Developer also chose: apply the reviewer's credit-text change now; make a new ticket for the legacy-ID auto-fill (T-018); allow the npm package `polygon-clipping` (MIT) for the offline scripts in `tool/geo/` only (not in the app).
Plan Part C (CEO):
- Country mask = the Natural Earth 50m polygon of the country in `assets/m0/ne_50m_admin_0_countries.geojson` (MYS, BRN). It is exactly the shape MapLibre draws.
- Malaysia: each district polygon is intersected with the MYS 50m land (outside parts are cut). Gap = land minus union of the clipped districts. Each gap piece goes to the district it shares the longest border with (nearest if none). Result: the districts tile the land exactly: no overshoot, no gap, no overlap. Area IDs stay the same (hash from the ORIGINAL name + centroid; do not recompute from the clipped shape).
- Brunei: Voronoi cells are clipped to the BRN 50m polygon (replace the geoBoundaries ADM0 outline as the mask in `tool/geo/gen_brn_voronoi.dart`). Edge cells follow the exact outline; only the inner borders are estimated (wavy). Sites outside the polygon move inside (existing step).
- Tools: `tool/geo/package.json` with devDependency `polygon-clipping` (own folder, NOT the repo root: the root has no package.json on purpose, so `scripts/check.mjs` still exits 2). Only npm install in `tool/geo/`. Record the version in `SOURCES.json`. Output assets keep the same codec and ids; `SOURCES.json` records `clippedTo` (file and sha256), counts, total area, gap area assigned.
- Credit text (reviewer): build `areaCredit` from the `credit` fields in `SOURCES.json` (pure function plus one asset read); add "simplified" and "derived" and "citypopulation.de".
- Tests (tdd): for MYS and BRN: union of areas equals the country polygon (total area within 0.1%); no area vertex outside the country polygon (tolerance 1e-7 deg); no overlaps (sum of areas equals the union area); same id set as before; no empty area; rings valid (>= 3 points, closed once); 2000 random points inside the country each lie in exactly one area. Credit test: text contains "simplified", "derived", "citypopulation.de", GeoNames and Natural Earth, and comes from SOURCES.json.
- Whole world marked: Country view uses the full 50m polygons (no gaps). Areas view exists only for countries with area data (MYS, BRN).
- Device check after: coast edge of areas equals the basemap coast (Borneo, Brunei, peninsula), no empty slivers when every area is marked, hatch and dash still show, tap on every area works, load time and frame times unchanged.

Failing tests Part C (Tester): `test/geo/area_clip_test.dart` (MYS and BRN, 6 tests each), `test/m0/area_credit_test.dart`, fixtures `test/fixtures/geo/mys_ids_v20261102.txt` (159 ids) and `brn_ids_v20261102.txt` (297 ids). Now 6 of 12 clip tests fail: MYS area sum 1.28% off (limit 0.1%), 5,936 vertices outside the country, 43 of 3000 sample points in no area; BRN area sum 7.29% off (areas 0.4937, country 0.4602), 1,385 vertices outside, 201 points in no area; 0 points in two or more areas in both. The credit test does not compile (`areaCreditFrom` missing). Already pass: country polygon found, id set and counts, no empty area, valid rings, approximate flags. Assumed: `String areaCreditFrom(Map<String, Object?> sources)` in `lib/m0/area_credit.dart` (must contain "simplified", "derived", "citypopulation.de", "GeoNames", "Natural Earth", "CC BY 3.0", "CC BY 4.0", no "TODO"; current `credit` fields say "Creative Commons Attribution 3.0 License", so the function or SOURCES.json adds the short names). New assets keep the names `MYS_adm2.v<digits>.json.gz` and `BRN_vor.v<digits>.json.gz` (test picks the newest by name). Not tested: sum of areas equals union area (sampling used instead).

Build notes Part C (Builder, 2026-11-30):
- Tools: `tool/geo/clip_adm2.mjs` (new; clips districts to NE 50m land, fills gaps), `tool/geo/package.json` + lock (`polygon-clipping` 0.15.7, devDependency, tool/geo only; `.gitignore` has `tool/geo/node_modules/`), shared helpers moved into `common.mjs`, `gen_brn_voronoi.dart` uses the NE 50m BRN mask. New assets `MYS_adm2.v20261130.json.gz` (170,849 B) and `BRN_vor.v20261130.json.gz` (75,077 B); old v20261102 files deleted (`BRN_adm0.v20261102` now unused). `pubspec.yaml`, `areaAssets`, `SOURCES.json` updated. Two runs give the same sha256.
- Malaysia: 159 areas; area sum 0 ppm from the country; gap fill added 0.3669 deg2 in 253 pieces (all by shared border); 0.708 deg2 outside the coast cut; no overlaps, no holes. Brunei: 297 areas, 0 ppm; 31 sites moved inside (up to 0.066 deg, about 7 km; `_maxSnap` 0.1 deg).
- Deviations: shapes are simplified before the clip (shared arcs once); source points 5 decimals, coast points 7 (5 moved them past the 1e-7 test limit); version tag 20261130 fixed in both scripts.
- Developer rule on missed islands (2026-11-30): a part with no overlap with the NE land stays as an `extra` shape, drawn in the basemap land colour (light `surface`, dark `outline`) even when unmarked; tappable. Done: `Area.extraPolygons` (default empty) in `lib/geo/geo_types.dart`; codec reads and writes an optional `extra` index list (version stays 1, old files load, bad index throws); `area_layer.dart`: extra parts are a second feature with the same id and `extra: true`, `extraLandFilter`, `extraLandColor`; `maplibre_probe.dart`: layer `areas-extra-land` below the status fill, opacity 1, re-added on each style. SOURCES.json has `extraParts`, `extraAreaKm2`, `extraAreas`. Extras: 91 parts, about 707 km2, in 20 districts (largest: Kudat 110 and 40, Labuan 95, Langkawi 68, Semporna 58, Beluran 26, Kuala Nerus 24 km2; Klang 21 and 17, Manjung 21, Lahad Datu 18, Mersing 15 and 14, Kota Kinabalu 14; the rest down to 0.01 km2). Labuan has extra parts only, so 158 areas have a land feature. Brunei: 0 extras.
- Credit: `areaCreditFrom` + `areaCreditText` (loaded once; credit sheet uses a FutureBuilder and scrolls). Tests changed (rule change): `test/geo/geo_assets_test.dart` (BRN mask now NE 50m; "sites in own cell" limit 280 to 260), `area_clip_test.dart` (skip extras; new "no extra part inside the country" test), `area_layer_test.dart`, `area_codec_test.dart`.
- 179 tests pass, analyze clean, debug APK builds. Side effect: `dart format` changed whitespace only in `lib/geo/{area_id,clip,natural_edges,voronoi}.dart`. Not checked on a device: islands, tap on an extra part. Not checked in script: union of all areas (polygon-clipping fails on it); the 3000-point test found no overlap.

Test report Part C (Tester, device S24+, profile build, 2026-11-30): PASS with limits. 179 tests pass, analyze clean, phone restored (font 1.0, airplane off), flutter run stopped. Shots `.shots/t4d_*.png`; CEO looked at `t4d_pen_marked1.png` (peninsula, light: districts tile the land, white = not visited, no empty gap, no colour over the sea) and `t4d_labuan1.png` (dark: districts and island shapes in land colour with outlines).
- Coast: no area sticks out past the basemap coast, dark and light (peninsula west and east, Borneo, Labuan, Brunei). Not done: Country vs Areas same-place comparison; close look at Sabah east and Semporna coast.
- Marking: partial (tapped a grid; no quick-mark control): about half the peninsula, Sarawak and Sabah west coast, most of Brunei. In marked parts: no empty gap between districts, none along the coast, no colour overshoot. Indonesia border and Brunei-Sarawak border: no gap. Not checked: Thai border, south peninsula, Sabah east.
- Islands: an unmarked island off Sarawak shows in land colour with outline (dark and light); tap sets Been and "Last tap" shows "Daro: Been"; Labuan and Langkawi show outlined (not tapped); Tioman turned orange after a tap. Not tested: Banggi, Semporna, Klang.
- Brunei: cells follow the outline, hatch and dash show, 297 shapes; edge cells tap ("Rumah Samawa: Been"). Credit sheet has "simplified", "derived", "citypopulation.de", GeoNames, Natural Earth, CC BY 3.0, CC BY 4.0; fits on screen (scrolling untested).
- Numbers: Malaysia area load GeoJSON 20 ms, add 92 ms (later 57 + 61), 159 shapes; Brunei 8 + 12 + 58 ms, 297 shapes; under 500 ms (a true cold Malaysia load not captured). Raster p90 10 s pan at deep zoom: Brunei 5.7 ms (before 5.5), Malaysia 5.8 ms (before 5.2); 0 janky frames. Theme switch: areas, extra island and marks return in light (light to dark not tested).
- Not tested: zoom out (adb cannot), pinch.

## Review verdict Part B and whole ticket (Reviewer, 2026-11-30)
VERDICT: PASS. BLOCKING: none. fix_loops 0.
CEO_RECOMMENDATION: (1) Build `areaCredit` from the `credit` fields in SOURCES.json (one source of truth); add "simplified" and "derived"; add "citypopulation.de" (upstream author of the Malaysia data). About 15 lines + 1 test; do before the legal check. (2) Decide the Part A `legacy_ids` auto-fill (about 40 lines + 1 test).
Evidence: gate re-run (analyze clean, 161 tests); both assets decoded (rings open, none under 3 points); `areasToGeoJson` closes each ring once, keeps holes, one MultiPolygon per area, [lon, lat], drops short rings (tested); lifecycle correct (switch back removes 4 layers then the source; new style resets and re-adds; calls queued so no double add; hatch image per brightness; page cancels subscriptions); expressions key 'id' sorted (tested); GEO-02 met (hatch + dash + chip + legend); CITY-06 met (load only on the switch); CITY-08 met (`MYS-H-<hash>`, `BRN-VOR-<geonameid>`); credit text matches SOURCES.json licences (the word "simplified" is missing; deferred by the CEO to the legal check); natural edges sound (Lipschitz 0.88; tests for no overlap, determinism, outline unchanged, shared edges, 1 site). All 4 acceptance criteria have evidence (load: Malaysia 189 ms, Brunei 70 ms cold, budget 500 ms). Controls 48 dp with labels.
Notes: `m0Areas` is a global singleton (stream controller and notifier never close): fine for M0. Not checked: tap stream on a device by the reviewer (used the Tester report); frame times after the layout fix; env.local.json (not opened).

## Review verdict Part C and whole ticket (Reviewer, 2026-11-30)
VERDICT: PASS. BLOCKING: none. fix_loops 0.
CEO_RECOMMENDATION: (1) Delete the unused `assets/geo/BRN_adm0.v20261102.json.gz` and its SOURCES.json entry. (2) Remove the stale `notInCountryShape` field from the MYS entry. (3) Make the overlap guard real: `clip_adm2.mjs:252-259` skips the union check when the union is NaN, so the guard never runs; use per-pair intersection areas so the tool fails loudly on a future overlap (about 10 lines).
Evidence: gate re-run (analyze clean, 179 tests); `clip_adm2.mjs` re-run in a scratch copy gives the same sha256 (ef809f37...) as SOURCES.json; BRN and NE sha256 match; geometry correct by construction (overlaps go to the lower id; extras = parts with no exact intersection with the NE land; gap = land minus districts, each piece to the district with the longest shared border, 0 pieces by nearest; shapes clipped to land; ids from the raw shapes and must exist in the previous asset); tests not weakened (extras exempt only from the tiling tests; new test checks extras lie outside the country; BRN site limit 280 to 260 because 31 sites moved into the 50m outline); codec backward compatible, bad `extra` index or type throws `AreaFormatException`; `polygon-clipping` 0.15.7 devDependency in `tool/geo/` only, locked, `node_modules` and `raw/` ignored, nothing in pubspec or the APK, root still has no package.json; app credit text matches SOURCES.json; formatting-only changes in `lib/geo` have no logic change. Whole T-004: all 4 acceptance criteria have evidence (load: Malaysia under 120 ms, Brunei 78 ms, budget 500 ms).
Not checked: `gen_brn_voronoi.dart` second run; no reviewer device test.

## Developer sign-off
- [x] Approved on: 2026-11-30 (after the Part C change request; cleanup applied after approval, gate re-run by the CEO: analyze clean, 179 tests, node overlap test 2 of 2)

