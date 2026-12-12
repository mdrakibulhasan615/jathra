---
id: T-032
title: Peak data build script and bundled peak asset
status: DONE
milestone: POST_MVP
complexity: high
tdd: true
ui: false
review: true
designer_codes: false
external: []
depends_on: []
completed: 2026-12-05
fix_loops: 0
---
✅ DONE 2026-12-05

# T-032 Peak data build script and bundled peak asset

## Goal
Repeatable script builds `assets/geo/peaks.v1.json` from Wikidata (MTN-01, MTN-03, MTN-05, MTN-07). Decisions: wayfinder/mountains/D-001, D-002, D-003, D-004, D-007 (.DONE.md).

## Acceptance criteria
- [x] Script (pattern of scripts/build_countries.mjs) pulls Wikidata SPARQL (psn: normalised m, BestRank, P2044/P2660/P625/P17 all/P4552/P30), descriptive User-Agent; raw responses cached in git-ignored folder; output deterministic.
- [x] Rows: prominence >= 600 m + always-in: country high points (197 default countries, main land: NL Vaalserberg, AU Kosciuszko, hand choice e.g. Gambia), challenge peaks, all MY peaks >= 1000 m. Excludes range/region/island classes and doubtful sub-peaks.
- [x] Hand fixes file (heights, high points, includes/excludes, MY checks) applied every run; MY peaks >= 1000 m each checked against a cited source, check noted in fixes file.
- [x] Fields: id `peak:<QID>`, name, height (whole m), prominence, lat/lon, countries[], continent(s), range, source; ranks world/continent/country (shared rank on whole m; tie order prominence then name); challenge membership for the 4 lists.
- [x] Never removes an id present in a previous version (check vs previous asset, like tool/geo previousAssetAreas).
- [x] Spot checks in tests: Kinabalu 4095 #1 MY, Tahan 2187, Korbu 2183 present, Everest 8849 #1 NP and CN, Vaalserberg present, Vinson no country rank, 14 eight-thousanders, Seven Summits 8 peaks.
- [x] Credit text recorded: "Mountain data: Wikidata (wikidata.org), CC0".

## Plan (Planner if high, else CEO)
- files: tool/geo/peaks.mjs (pure), tool/geo/build_peaks.mjs (I/O, `node tool/geo/build_peaks.mjs [--refresh]`, reuse common.mjs), tool/geo/peaks_fixes.json, tool/geo/peaks.test.mjs (fixtures), tool/geo/peaks_asset.test.mjs (built asset); cache tool/geo/raw/wikidata/ (already ignored); out assets/geo/peaks.v1.json + pubspec entry + SOURCES.json key (CC0, credit, fetchDate from cache meta).
- SPARQL: POST WDQS, sequential 1 s gap, 3 retries (Retry-After), UA `JathraPeakBuild/1.0 (...)`. Q1 prominence BestRank psn bands [600,1500),[1500,3000),[3000,inf) ids only; Q2 high points VALUES 197 iso3 P298 + P610 minus P576; Q3 MY P17 Q833 height >= 999.5; Q4 details VALUES batches 250 (P2044/P2660/P625/P17+P298/P30/P4552/P31/P361/labels en|mul), group in JS. Cache file name = name + sha256(query)[:12].
- pure fns: groupBindings, normalise (Math.round, 5 dp, conflicts -> fixes else max + conflicts.txt, continent map + country fallback), applyFixes, selectRows, dropDoubtfulSubPeaks (P361 to higher kept parent), resolveHighPoints (fail on missing/ambiguous), rankRows (1 + count higher whole m; world/continent/country), challengeMembership (hp, seven bass+messner, 8000, my10), checkMy, missingIds, serialise, buildAsset.
- determinism: order height desc, prom desc (null last), name codepoint, id; fixed key order; one peak per line; no Date.now.
- asset: {version, credit, wikidataFetched, totals, challenges{hp,seven{bass,messner},"8000",my10}, peaks[{id,name,height,prominence,lat,lon,countries,continents,range,source,rank{world,continent,country},challenges,highPointOf}]}.
- fixes keys: countryIso, highPoints, include, exclude, excludeClasses, peaks, challenges, myChecks {qid:{name,height,source,checked}}.
- never remove: prev ids = current peaks.v1.json + newest other peaks.v*.json; missing id fails build.
- tests: fixture tests (rounding, conflicts, class exclude vs always-in, sub-peak drop, shared rank, border peak, checkMy, missingIds, byte-equal rebuild) + asset spot checks per acceptance.
- dev answers 2026-12-05: MY checks by Builder from web sources (Wikipedia lists, JUPEM, Peakbagger), cite each. No-item high point -> nearest Wikidata item marking the point, note in fixes; all 197 keep a high point. UA without contact.
- my10 may shift per data version (ok). ~3.3-3.6k rows expected.
## Build notes (Builder)
- files: tool/geo/peaks.mjs, build_peaks.mjs, peaks_fixes.json (new); assets/geo/peaks.v1.json (1.0 MB, 3324 rows); SOURCES.json key; pubspec asset; PROJECT_CONTEXT Commands line.
- result: geo tests 61/61, analyze clean, rerun byte-equal. 79 height conflicts -> tool/geo/raw/wikidata/conflicts.txt.
- MY: 120 checked (27 en.wiki, 23 ms.wiki, 3 en articles, 67 GeoNames = not independent, Wikidata imported from it); 25 heights set to cited value. Peakbagger blocked (Cloudflare).
- MY excluded 17: 6 Kinabalu plateau sub-peaks, 1 Rabong duplicate, 9 no height source, Mount Alab (2050 vs 598). Doubtful: Inas 1341 (vs 1801/1454), Bintang False 1373, Pagon Periok 1685, Dayang Endah 1576.
- hand high points: GMB Sare Firasu Hill Q130316616 51 m, MDV Villingili Q176749, SEN Felo Barkere Q130372737 (no coords on item), COL Cristobal Colon Q578862, SRB Midzor Q962856, TZA Kilimanjaro Q7296, NLD Vaalserberg, AUS Kosciuszko.
- deviations: batch split into 4 queries (504); optimizer hint; countries restored (Vaalserberg NLD, Hermon LBN+SYR, Felo Barkere SEN); 8080 m -> "Gasherbrum I"; no en/mul label -> lowest label any language (91 peaks); new key excludeNotes; build fails if 8000 list != fixes.
- open: ARE high point Jebel Jais has only OMN in countries; 69 no-country peaks (Antarctica); MY peaks missing in Wikidata not in asset (Sinsing, Kaingaran, Yong Yap).
## Test report (Tester)
- run 1 PASS: geo 61/61, analyze clean, flutter test pass (+577 ~57 skip), supabase 119/0, cache rebuild byte-equal. Never-remove covered by fixture only (v1 is first asset). 1 data defect: ARE hp Jebel Jais Q3492099 countries [OMN].
- CEO fix after PASS: peaks_fixes.json Q3492099 countries [ARE,OMN] -> ARE rank 1; rebuild ok, geo 61/61.
- tdd failing list: tool/geo/peaks.test.mjs (23, fixtures; ERR_MODULE_NOT_FOUND peaks.mjs), tool/geo/peaks_asset.test.mjs (13 spot checks; ENOENT asset + needs peaks_fixes.json). API contract in header comment of peaks.test.mjs (buildAsset({bindings,isos,hpCandidates,fixes,prevIds,fetched}) -> {json,asset,conflicts}).
## Review verdict (Reviewer)
<!-- VERDICT: PASS | NEEDS_FIXES -->
- VERDICT: PASS. BLOCKING: none. Geo 61/61 after ARE fix; asset sha matches SOURCES.json.
- rank/tie, never-remove (all peaks.v*.json, throw before write), retries (4 tries, 120 s, Retry-After cap 300 s), stable contract, CC0, no OSM, no personal data: ok.
- non-blocking: failed --refresh may leave half-updated cache (asset safe); Mount Scenery + The Quill no country/continent (Wikidata NL no ISO); 10 non-Latin names; myChecks "Gunung Bieh\r" stray escape (unused); QID merge would block build (no redirect fix).
- CEO_RECOMMENDATION: before public release, developer checks 70 GeoNames-only MY heights + Inas, Bintang False, Pagon Periok, Dayang Endah, Mount Alab vs Peakbagger/JUPEM (1-2 h, fixes file only).

## Developer sign-off
- [x] Approved on: 2026-12-05 (MY height check archived to Deferred Recommendations)
