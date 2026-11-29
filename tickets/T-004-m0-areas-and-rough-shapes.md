---
id: T-004
title: m0-areas-and-rough-shapes
status: BLOCKED
milestone: MVP
complexity: high
tdd: true
ui: true
designer_codes: true
depends_on: [T-003]
completed:
fix_loops: 0
---

# T-004 m0-areas-and-rough-shapes

## Goal
Load Malaysia area shapes (geoBoundaries ADM2) per country (CITY-06). Colour areas. Make rough Voronoi shapes for one small country with no data (D7). Use stable area IDs (CITY-08). Record source, version and licence.
Spec: PLAN_OVERVIEW.md. Context: PROJECT_CONTEXT.md.

## Acceptance criteria
- [ ] Malaysia areas show and colour correctly.
- [ ] Rough shapes lie in the correct part of the test country.
- [ ] Import script is repeatable and records source and licence.
- [ ] Area load time is measured and written down.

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

## Design (Designer)
## Build notes (Builder)
## Test report (Tester)
Part A PASS. 92 tests, analyze clean, debug APK builds (182.4 MB; geo assets 216 KB). Licence guard: CC BY 4.0 ok, 3.0 ok, NC rejected. SOURCES.json sha256 matches for MYS_adm2, BRN_adm0, BRN_sites. Scratch checks: MYS 159 areas, unique ids, 271 valid rings, none zero area; BRN 297 unique cells, area sum error 0.00014%, 2000 random points each in exactly one cell. Git ignores `tool/geo/raw/` and `env.local.json`.
- Minor gap: `BRN_vor.v20261102.json.gz` has no `assetSha256` in SOURCES.json.
- Not measured: load time on the phone (phone not connected). Desktop 6-7 ms. Network scripts not re-run.
## Review verdict (Reviewer)
Part A: VERDICT: PASS. BLOCKING: none.
CEO_RECOMMENDATION: make `fetch_adm2.mjs` compare each new import with the last asset (name + nearest centroid) and write old-to-new pairs into `legacy_ids` automatically. The 3-decimal centroid hash changes after almost any upstream edit, so CITY-08 needs this across releases. About 40 lines plus 1 test. Decide at the Part B check-in.
Minor: `common.mjs:30` checks MAX_BYTES after the full body is in memory (check Content-Length or count the stream). `fetch_geonames.mjs:58` puts `fetchDate` in the asset (sha changes each rerun). `BRN_vor` has no `assetSha256`. `.gitignore` geo block is doubled. MYS credit says "geoBoundaries" twice; add "simplified" before the legal check.
Not checked: rerun gives same sha256; JS `fnv1a` equals Dart `areaId` (no test); S24+ load time.

## Developer sign-off
- [ ] Approved on:

