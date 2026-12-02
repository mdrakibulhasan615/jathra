---
id: T-007
title: m0-report-go-no-go
status: DONE
milestone: MVP
complexity: normal
tdd: false
ui: false
designer_codes: false
depends_on: [T-003, T-004, T-005, T-006]
completed: 2026-12-01
fix_loops: 2
---

# T-007 m0-report-go-no-go
✅ DONE 2026-12-01
Developer decisions (2026-12-01): (1) KEEP the stack and ACCEPT the unmet M0 gate (iOS waived by D2; real Timeline import moved to M5). (2) Mapbox cap plan: STAY UNDER 100 MAU for the beta; decide about a card before the public release. (3) Mapbox globe fill: "depends": switch to the 50m shapes if the globe's country shapes do not match the selection fill as on the flat map. CEO check: the Mapbox fill (110m) does not match the accurate basemap coast (`.shots/t3_borneo_map.png`), so the condition is met: a small follow-up switches the globe fill to 50m and checks it on the phone. (4) Real Android Timeline export: BEFORE M5. Open: the Mapbox usage page was not read yet (developer: "not checked yet"); the codes for Kosovo, North Cyprus, Somaliland and the two territories are decided before M1 data (T-009). The report needed 2 review rounds (fix_loops 2; the last fix was a one-sentence wording change applied by the CEO without a third review).

## Goal
Write the M0 report. Say go or no-go on the stack. List risks, measured numbers and changes to the plan. Ask the developer to decide.
Spec: PLAN_OVERVIEW.md. Context: PROJECT_CONTEXT.md.

## Acceptance criteria
- [x] Report is in the ticket.
- [x] Developer decides: keep stack or change it.

## Report (drafted by the Planner from the DONE tickets, pasted by the CEO, 2026-12-01)
CEO corrections to the draft (checked against the tickets): the Natural Earth 50m file is 3,083,490 bytes (about 3.1 MB), not about 5 MB (T-017); theme switch raster p90 is 4.1-4.2 ms, p99 about 4.7 ms (T-015), not 3.7-3.9.

WARNING: Nothing was tested on iOS. The local database, Supabase and RevenueCat were not tested in M0.

### 1. Verdict per stack part
- Flutter + Android: GO. The app runs on the S24+. Analyze is clean; 208 Dart tests and 24 node tests (T-001, T-005, T-018). Debug APK 182.4 MB (T-004). First Mapbox debug build took 642 s (T-003).
- Mapbox (globe, 3D terrain; free tier, 100 MAU hard cap, no card): GO WITH CONDITIONS. The globe and the 3D route work (T-003, T-005). It is the only Android globe. Condition: Mapbox stays the globe and 3D provider only (D17). The Mapbox usage page is not read (not verified).
- MapLibre flat map, own style (Natural Earth 50m, offline): GO. Flat pan raster p90 4.6 ms. No user cap (T-017). A lower-end phone is not tested.
- Area data (geoBoundaries, rough shapes, clip, extras, legacy ids): GO WITH CONDITIONS. Malaysia 159 districts, Brunei 297 rough cells (T-004). Edges equal the NE 50m shape. Missed islands stay as extras. Legacy ids work (T-018). Conditions: legal check for CC BY 3.0; the legacy-id matcher is not tested on real upstream data.
- Timeline parsers: GO WITH CONDITIONS. 52 tests pass (T-006). The Android shape is from memory and never tested on a real export. The iOS shape is a guess (D2). Old Takeout formats are not supported. A real Android file is needed.
- Local database and Supabase: NOT TESTED. They start in M1 (T-008, T-009, T-011).
- RevenueCat: NOT TESTED. M4 item (D10).
M0 gate: NOT MET. "Import and show a trip" was not done on any platform: no real Timeline file was used, parser output was never drawn, and the T-005 route is hand-made demo data. iOS was not tested (D2). "Malaysia areas display and colour correctly": MET on Android (T-004).
Overall: GO WITH CONDITIONS. Keep the stack. The developer must accept the unmet M0 gate: iOS waived (D2) and the real Timeline import moved to M5 (decision 5). Start M1 after the developer answers section 6.

### 2. Measured numbers (S24+, profile build, ms)
| Case | Number | Ticket |
|---|---|---|
| Mapbox globe idle, raster p90 | 9.0 | T-003 |
| Mapbox globe drag, raster p90 | 7.9 | T-003 |
| Mapbox flat pan, raster p90 | 8.1 | T-003 |
| Mapbox 10 taps, raster p90 | 9.0 | T-003 |
| Pass line was 8 ms: missed by about 1 ms, no visible stutter, reviewer accepted | - | T-003 |
| MapLibre flat pan (own style, dark), raster p50 / p90 / p99 | 3.5-3.6 / 4.6 / 5.4-5.8, 0 jank | T-017 |
| MapLibre 10 taps, raster p90 / p99 | 6.7 / 8.3 | T-017 |
| Areas, Malaysia pan, raster p90 | 5.2 (5.8 after clip) | T-004 |
| Areas, Brunei zoom, raster p90 | 5.5 (5.7 after clip) | T-004 |
| Areas load, Malaysia, cold (parse + GeoJSON + add), BEFORE the clip (199,181-byte asset) | 17 + 33 + 139 = 189; after the clip: warm 20 + 92 (later 57 + 61), cold not measured | T-004 |
| Areas load, Brunei, cold, BEFORE the clip | 3 + 12 + 55 = 70; after the clip: 8 + 12 + 58 (cold or warm not recorded) | T-004 |
| Area load budget | 500 (PASS before and after the clip; a true cold Malaysia load after the clip is not captured) | T-004 |
| Area decode only, Malaysia, BEFORE the clip | 41 first run, 7-15 later | T-003 |
| 3D terrain idle, raster p90 / UI p90 | 8.0 / 13.3 | T-005 |
| 3D replay A, raster p90 / UI p90 | 4.6 / 5.8 | T-005 |
| 3D replay B light, raster p90 / UI p90 | 5.1 / 6.6 | T-005 |
| 3D drag by adb (78 frames, weak sample), raster p90 / UI p90 | 3.9 / 5.2 | T-005 |
| 3D total frame, gfxinfo p50 / p90 / p99 | 7 / 13 / 21, 1.0% janky | T-005 |
| Theme switch, raster p90 (p99 about 4.7) | 4.1-4.2 | T-015 |
| Memory, PSS Mapbox page | 740 MB (graphics 420) | T-003 |
| Memory, PSS MapLibre page | 709 MB (graphics 388) | T-003 |
| Memory, PSS 3D page | 832 before, 869 after 5 min idle, 759 after leaving | T-005 |
| Asset, Natural Earth 110m (Mapbox globe) | 838,726 bytes | T-003 |
| Asset, Natural Earth 50m | 3,083,490 bytes | T-017 |
| Asset, Malaysia areas | 170,849 bytes (v20261130; 199,181 before the clip) | T-004 |
| Asset, Brunei cells | 75,077 bytes (v20261130; 79,871 before the clip) | T-004 |
| Screen record of the 3D replay (20 s) | 8.8 MB | T-005 |
Not measured: battery, cold start time, time to first map on a slow network, 50m parse time on the globe, any lower-end phone.

### 3. What M0 proved, and what it did not
Proved (on one Android phone):
- Both providers draw country colours and tap cycles (been, lived, wishlist, unmarked). Theme switch keeps the colours (T-003, T-017).
- A flat map with our own style works offline with no user cap (T-017).
- Area shapes for one country load fast and fit the basemap coast (T-004).
- A 3D terrain route with replay runs at frame times near the globe (T-005).
- Parsers pass fixture tests (T-006). On the map, colour is the only cue; icons and text are only in the legend chips and the "Last tap" line (T-017). The production map needs a hatch or icon cue (hatch and dots tokens exist). On the Brunei rough shapes, the hatch, the dashed outline and the "Approximate shape" chip mark the shape as approximate. They do not show the status (T-004).
Not proved:
- The plan success line "Both platforms import and show a trip": NOT MET. No trip was imported and shown on any platform: no real Timeline file was used, parser output was never drawn, and the T-005 route is hand-made demo data. Only Android was tested.
- Any iOS behaviour (D2).
- Sync, auth, storage, photos, subscriptions.
- Behaviour with a weak phone, a slow network, or no network for Mapbox.
- Real battery cost.

### 4. Risks
| Risk | Level | Owner |
|---|---|---|
| Mapbox 100 MAU hard cap. Above it, Mapbox needs a card or the globe and 3D must change. Plan: only the globe and 3D start the SDK (D17). Free-tier numbers came from a developer screenshot (T-003). Whether terrain tile requests count is not verified. | High | Developer |
| Timeline formats not verified (Android from memory, iOS a guess). The importer may fail on real files. | High | Developer |
| Memory: the 3D page uses 759-869 MB PSS; map pages 709-740 MB. A weak phone may kill the app. | Medium | Builder |
| Map data accuracy: 50m shapes lose small islands (the extras rule keeps them in areas). Disputed borders. Kosovo, North Cyprus, Somaliland and two territories have no ISO code (KOS, CYN, SOL, IOA, ATC). | Medium | Developer |
| Offline: the MapLibre flat map works offline. Mapbox shows its own error text with no network (T-003). OpenFreeMap tile cache limit 3,000 tiles / 50 MB (T-017 research; not used). | Medium | Builder |
| Supabase free-tier limits are not verified (D8). | Medium | Developer |
| Licences: geoBoundaries CC BY 3.0, GeoNames CC BY 4.0, Natural Earth public domain; OSM and OpenFreeMap credit (not used). Legal check before public release (D15). | Medium | Developer |
| Idle rendering battery cost is not measured. The 3D map renders at idle (UI p90 13.3 ms) (T-005). | Medium | Tester |
| iOS is not tested at all (D2). No Mac, no Apple account. | Medium | Developer |
| The Mapbox pk. token is inside the APK by design (T-003 review). Keep it public-scope only; rotate it if abused. | Medium | Developer |
| Developer and test phones count toward the 100 MAU. Reinstalls or cleared app data may count as new users (not verified). | Medium | Developer |
| Raw Timeline location privacy: TL-05 hide places, TL-07 delete the raw copy, no personal files in git. | Medium | Builder |
| Supabase row-level security and storage rules are not designed yet (NFR-02, T-008). | Medium | Builder |
| Account deletion and GDPR obligations are in M1 (SAFE-03, T-013). | Medium | Builder |
| Marks reset when the provider switches (T-017). M1 needs one shared state (D17). | Low | Builder |
| Legacy-id matcher untuned on real data; `fetch_adm2.mjs` not run end to end (T-018). | Low | Builder |
| Known polish items: `legLine` antimeridian bug for M5, the 3D "slow tiles" note (T-005), T-002 and T-015 items. | Low | Builder |

### 5. Changes since the plan was written
- D15: Malaysia ADM2 licence is CC BY 3.0 (accepted). Area ids are a hash of name + rounded centroid.
- D16: Mapbox free tier, no card, 100 MAU cap. The own-drawn map (T-016) was cancelled (not accurate, too costly). The MapLibre demo style was dropped.
- D17: Flat map = MapLibre with own style. Globe = Mapbox. 3D route stays on Mapbox. Districts go on the flat map first.
- T-017 added (MapLibre custom style). T-018 added (automatic legacy area ids, CITY-08). T-015 added (theme switch glass-shatter) after the developer asked.
- Extras rule: missed islands stay as land-coloured extra shapes (developer rule, T-004).
- The plan said M0 takes 2-3 weeks. This report is based on one phone and one platform.

### 6. Decisions the developer must make now (recommended answers)
1. Keep the stack (Flutter, Supabase, Mapbox for globe and 3D, MapLibre flat, RevenueCat, local DB)? Recommend: yes.
2. Mapbox cap plan: add a card later, or keep Mapbox as the globe and 3D provider only and stay under 100 MAU? Recommend: stay under 100 MAU for the beta (12 testers plus developer and test phones fit; the count is not verified on the usage page); decide about a card before the public release. Read the Mapbox usage page first.
3. Mapbox globe fill: 110m or 50m? Recommend: 110m for the beta (smaller, tested); change to 50m only if small islands matter on the globe.
4. Codes for Kosovo, North Cyprus, Somaliland and the two territories (KOS, CYN, SOL, IOA, ATC)? Recommend: decide before M1 data; keep the current codes as internal ids; map them in a stable table with a name field.
5. Get a real Android Timeline export to verify the parser? Recommend: yes, one export before M5; the private copy stays out of git; test with a made-up copy in the repo.
6. Start M1 now, and accept the unmet M0 gate (iOS waived by D2; real Timeline import moved to M5)? Recommend: yes. Start T-008 (database and access rules). M1 depends on this report.
7. Open the Mapbox usage page and report whether terrain tile requests show. Recommend: do it before decision 2.
(The Planner ran no new test. All numbers come from the named tickets.)

## Review verdict (Reviewer), round 1, 2026-12-01
VERDICT: NEEDS_FIXES (fix_loops 1). Blocking (all CEO, document edits, done by the CEO): (1) state clearly that the M0 gate is NOT MET (no trip imported and shown on any platform); (2) "GO WITH CONDITIONS" must add that the developer accepts the unmet gate (iOS waived D2, real Timeline import moved to M5); (3) "Colour does not stand alone" was too strong (on the map colour is the only cue; icons and text only in legend chips and "Last tap", T-017); (4) cold loads 189 ms, 70 ms and the 41 ms decode are from before the clip (after the clip: warm Malaysia 20 + 92 ms, cold not measured); (5) five risks added (pk. token in the APK, test phones count toward 100 MAU, Timeline privacy, Supabase RLS not designed, account deletion and GDPR); (6) "12 testers fit" now says plus developer and test phones (count not verified). All other numbers match the DONE tickets (rows 43-69, 208 Dart and 24 node tests, 182.4 MB, 642 s, 52 tests, 159 districts, 297 cells, byte sizes, OpenFreeMap 3,000 tiles / 50 MB, KOS/CYN/SOL/IOA/ATC); D15-D17 and the 2-3 week estimate match PROJECT_CONTEXT.md and PLAN_OVERVIEW.md:233; recommendations 1-5 and 7 follow from the evidence. Not checked: env.local.json (not opened).
The CEO applied all six fixes in the Report above and sent it back for a second review.
Round 2 (2026-12-01): VERDICT: NEEDS_FIXES (fix_loops 2). Fixes 1-6 are correct and in the right places (gate lines 38-39, 81, 122; colour cue 79; load numbers 53-56; five new risks 99-103; MAU text 118); "M0 gate: NOT MET" is honest and clear (checked against T-004:101-102,156-157 and PLAN_OVERVIEW.md:233). One blocking wording fix: the new last sentence of the colour-cue line was misleading: on the Brunei cells the hatch, the dashed outline and the chip mark the shape as approximate; they do not show the status, so the status is still colour only. Non-blocking: the Brunei "after the clip: 8 + 12 + 58" load does not say cold or warm. The CEO applied both edits (a wording-only change, no third review pass). Because fix_loops reached 2, the CEO consults the developer at DEV_CHECKIN and discloses this.

## Plan (Planner)
## Design (Designer)
## Build notes (Builder)
## Test report (Tester)
## Review verdict (Reviewer)

## Developer sign-off
- [x] Approved on: 2026-12-01 (keep the stack; unmet M0 gate accepted)

