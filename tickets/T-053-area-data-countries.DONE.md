---
id: T-053
title: "Area data: SGP THA IDN VNM PHL"
status: DONE
milestone: MVP
complexity: normal
tdd: true
ui: false
review: false
designer_codes: false
external: []
depends_on: []
completed: 2026-12-13
fix_loops: 0
---
✅ DONE 2026-12-13

# T-053 Area data: 5 new countries

## Goal
Repeatable build of area files for SGP, THA, IDN, VNM, PHL, same format as MYS/BRN (CITY-02, CITY-08, §10).

## Acceptance criteria
- [x] One command builds all 7; versioned gz files; SOURCES.json has source, licence, credit, hash, count per file.
- [x] Only licences that allow commercial use with credit (no GADM, no share-alike surprise; report each).
- [x] No usable ADM2: next level or generated (like BRN); else country left unsupported and reported.
- [x] MYS/BRN area ids unchanged; new ids stable across rebuilds; clipped to country shape.
- [x] Gz size per country reported; app parse time for the largest (IDN) acceptable. (host test only, not phone)
- [x] Manifest (iso3, version, file, sha256, size) for T-055.

## Plan (Planner if high, else CEO)
- new `node tool/geo/build_areas.mjs`: reuses fetch_adm2.mjs + clip_adm2.mjs + common.mjs; per-country config (ADM level, TOL). clip_adm2: MYS-only credit + 400 KB cap become per-country.
- SGP THA IDN VNM PHL -> assets/geo/<ISO>_adm<N>.v<build>.json.gz (same area_codec format). NOT in pubspec.yaml (T-055 downloads). Raw cache reused on rebuild (stable ids).
- MYS/BRN: committed files frozen (not rebuilt); listed in manifest.
- manifest assets/geo/areas_manifest.json: {"version":1,"countries":[{iso3,version,file,sha256,size}]}; SOURCES.json entry per file (url, licence, credit, assetSha256, areaCount|featureCount).
- licence: existing licenceOk (CC BY 3/4, PD). Refused -> other ADM level or generated, else unsupported + reason.
- tests: node --test tool/geo/*.test.mjs; flutter test test/geo (ids unique, clipped, IDN parse time).
CEO decisions 2026-12-13 (developer delegated; downloads approved):
- SGP: generated areas like BRN (GeoNames sites, CC BY 4.0, Voronoi clipped to country shape), neighbourhood/planning-area level; add to manifest.
- PHL: ADM3 (cities/municipalities), replaces ADM2 provinces; if asset > ~1.5 MB gz raise TOL.
- VNM: exclude Hoang Sa + Truong Sa (disputed) entirely.
- IDN: exclude non-district features (Hutan, Danau, Danau Toba, Waduk Cirata...); their land joins neighbours.
- VNM pre-2025 districts: keep. THA: keep.
## Design (Designer)
## Build notes (Builder)
cmd: `npm --prefix tool/geo install` once, then `node tool/geo/build_areas.mjs [--refresh]` (needs `dart` on PATH). MYS 170849 B / BRN 75077 B frozen.
SGP generated, GeoNames CC BY 4.0, 129 areas, 35408 B | THA ADM2 CC BY 3.0 IGO, 928, 623328 B
IDN ADM2 CC BY 3.0 IGO, 514, 391952 B | VNM ADM2 CC BY 3.0 IGO, 706, 409985 B | PHL ADM3 CC BY 3.0 IGO, 1647, 488042 B (tol 0.002)
SGP: PPL* + PPLX with population > 0, no PPLC (rest mostly demolished kampongs). 50m outline = 8 points: cells rough, 11 sites moved inside.
excluded (common.mjs): IDN Hutan, Danau, Danau Toba, Waduk Cirata, Wadung Kedungombo (land joins neighbours); VNM Hoang Sa, Truong Sa.
gen_brn_voronoi.dart takes [ISO3] [VERSION]; BRN output byte-identical (run + sha). PHL ADM2 file + SOURCES entry removed.
legacy noise fixed: same id = same area, not re-matched; empty report not written (+1 node test).
rebuild x2: all gz, SOURCES, manifest, SGP_sites sha same. node 71/71, flutter test/geo + area_credit 117 pass, analyze clean.
untested: --refresh, phone parse time, full flutter suite, apk.
next (T-055/056): area_credit.dart shows bundled assets only; downloaded countries need their SOURCES credit shown.
## Test report (Tester)
tests first: tool/geo/areas_manifest.test.mjs (9 fail), test/geo area_clip|geo_assets|legacy_ids (5 fail), helper test/geo/geo_fixtures.dart. existing tests pass.
contract: file `<ISO>_(admN|vor).vYYYYMMDD.json.gz`; entry version = that date; SOURCES key = file (url|generatedFrom, licence, credit, assetSha256, areaCount|featureCount); no unlisted *.json.gz in assets/geo; >=1 new country; decode <1000 ms.
at TESTING: run build twice, compare sha (id stability).
2026-12-13 PASS: node geo 70/70, analyze clean, flutter test 908 pass, apk debug OK (new files not bundled), build x2 sha unchanged, MYS/BRN = HEAD. review: not needed.
minor (not fixed): first rebuild adds legacyIdReport noise to SOURCES.json; stable after. IDN has non-district areas (Hutan, Danau, Danau Toba, Waduk Cirata). untested: phone parse time, --refresh.
2026-12-13 PASS (after CEO decisions): node 71/71, analyze clean, flutter test 914 pass, apk debug OK, rebuild sha unchanged, MYS/BRN = HEAD; 0 gaps/overlaps (samples).
note for T-056: points near coast (Sentosa, central Surabaya, Iloilo, Tagbilaran) hit no area: outside coarse NE 50m outline (1-3 km).
## Review verdict (Reviewer)
not needed (review: false).

## Developer sign-off
- [x] Approved on: 2026-12-13 (developer M4 auto-run instruction)
