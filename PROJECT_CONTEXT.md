# PROJECT_CONTEXT
<!-- State ledger: what is true NOW. Max ~80 lines. Terse. Replace facts, do not append. No history: git, ticket files, docs/context-archive-2026-12-04.md. -->
<!-- Full spec: PLAN_OVERVIEW.md (IDs: GEO, CITY, MTN, PHO, SOC, TRIP, TL, ENT, SAFE, NFR). -->

## Current
- Milestone: M1 (MVP) DONE 2026-12-05.
- Milestone M2 Mountains (POST_MVP) started 2026-12-05. Map DONE; spec PLAN_OVERVIEW §4 "M2 spec". Roadmap T-032..T-041 approved 2026-12-05. T-032..T-041 DONE (T-041 3D hero Kinabalu + Everest camps/route, kept; T-040 summit stats + credits; T-039 map pins + filter; T-038 peak_reports: migration 20261209000100 live; peaks asset; drift v2 peaks/climbs/wishlist, lib/data/peaks_repository.dart; climbs/wishlist sync+export+delete; Mountains tab + mountain page lib/app/mountains/; climb photos: migration 20261208000100 live). M2 DONE 2026-12-12 (review PASS). Current: checkpoint commit, then M3 milestone chat (HANDOFF.md). T-043 waits for phone check. Beta ES11, ES12 still open (developer, parallel).

## Goal
Android app "Jathra" (id `com.jathra.app`; Dart package `summit_tracker`): colour a world map, log countries/mountains, photos, trips, friends. Free; Premium later.

## MVP
In: M0 proofs + M1 core (guest mode, country logging, sign-in email+Google, offline sync, private photos, export, account deletion, beta APK). Out: M2-M5, iOS, Apple sign-in, paywall.

## Stack
- Flutter 3.50.1 (C:\dev\flutter), JDK 17, Android SDK 36. Supabase (Postgres, auth, storage). Flat map: MapLibre own style. Globe + 3D: Mapbox. Local DB: drift (SQLite). RevenueCat in M4.
- Budget ZERO: free tiers only; flag every paid step. Android only; keep code platform-neutral.
- Device: SM-S918B (S23 Ultra), adb serial R5CW22W65RF. Older "S24+" notes mean this phone.

## Commands
- Test: `flutter test` | DB tests: `npm --prefix supabase/tests test` (PGlite)
- Lint: `flutter analyze` | Build: `flutter build apk --debug` (~4 min first; device: add `--dart-define-from-file=env.local.json`, else no Supabase/account)
- Gate: `node scripts/check.mjs` exits 2 here: run the three above.
- Screenshot: `node scripts/shot-device.mjs android .shots <name>` (540 px; `SHOT_FULL=1` for small text)
- drift codegen: `dart run build_runner build --delete-conflicting-outputs` (commit `*.g.dart`, `drift_schemas/`). Countries: `node scripts/build_countries.mjs`. Peaks: `node tool/geo/build_peaks.mjs [--refresh]` (WDQS cache tool/geo/raw/wikidata/; hand fixes tool/geo/peaks_fixes.json). Geo: `node --test tool/geo/*.test.mjs`. 3D peaks: `python -I tool/geo/bake_peak3d.py` (commands per peak: assets/peaks3d/SOURCES.md).

## Contracts (active)
- Supabase: 8 migrations live (T-008, T-012 photos, T-013 rpc delete_account, T-037 climb photos, T-038 peak_reports (insert-only, 10/day), T-034 climbs + peak_wishlist: owner RLS, CHECKs route<=200 partners<=300 notes<=2000, FK cascade). Push new ones: `npx supabase db push --remote --yes` only after the developer says yes.
- Photos (T-012): online-only, sign-in required, not in drift. Table public.photos (owner-only RLS, limit trigger P0001 photo_limit_total/photo_limit_place/photo_too_large). Private bucket 'photos' (path `<uid>/<id>.jpg`, `_t.jpg` thumb, 400 KB, jpeg). Signed URLs only. Row delete needs objects removed first. Keys in env.local.json (git-ignored): SUPABASE_URL, SUPABASE_ANON_KEY (publishable only), GOOGLE_WEB_CLIENT_ID, Mapbox pk.
- Email sign-in: "Confirm email" OFF (beta only; real SMTP + domain before public release).
- Local DB: drift schemaVersion 2. `dirty` flag + soft delete for sync (T-011); climbs (uuid id) + wishlist (PK peakId) same pattern. Peaks reload when asset version > Meta peaks_version; never delete peak ids.
- Country ids: 197 default (193 UN + VAT, PSE, TWN, KOS). CYN, SOL, IOA, ATC only with "include territories". Antarctica not counted. Ids never change.
- Area ids: hash of name + rounded centroid. Marks are one shared state across map providers.

## Decisions (in force)
- D3/D4: guest logs without sign-in; data stays on phone, syncs after sign-in; back-up prompt at 10 entries, then every 10 more.
- D5: M1 sign-in = email + Google.
- D6: beta = APK link, 12+ testers.
- D8: plan limits in server config, low for beta; strong image compression; storage guard.
- D10: no purchases until M4; manual plan switch for tests.
- D12: local git only, no remote.
- D15: geoBoundaries MYS ADM2 CC BY 3.0 (credit in app); legal check before public release.
- D17/D18: Mapbox only on the globe screen (100 MAU cap; 3 of 100 used); card decision before public release.
- D20: dark liquid glass only; Outfit font; Phosphor Light icons; bottom glass pill. Spec: wayfinder/glass-redesign/SPEC.md.
- M2 Mountains: spec PLAN_OVERVIEW §4 "M2 spec"; detail wayfinder/mountains/D-001..D-012. Key: Wikidata CC0 only (no OSM); id `peak:<QID>`, never removed; ranks "in Jathra", never "world"; 3D hero = pre-baked Copernicus GLO-30 + Sentinel-2, 2 test peaks then keep/drop gate.
- D14 OPEN (not blocking MVP): lifetime purchase, trip limits, min age (proposed 13), challenge/summit/rank rules, logo is temporary.

## Gotchas
- Never run `dart format` on the project.
- Glass: no Opacity/ImageFiltered/overscroll stretch above a Glass; no per-item RepaintBoundary behind Glass; scroll clamping, overscroll off.
- Shell Scaffold `resizeToAvoidBottomInset: false` (map never resizes with keyboard).
- Sheets: `showGlassSheet`; map sheets `passThroughTaps: true`. Dialogs: Cancel first (autofocus), then destructive.
- Error logs via `safeError` only (no personal data). Never print env.local.json. Never commit `.shots/*.png` or env.local.json.
- Globe is disposed on leave (T-014; frees ~220 MB PSS) and reloads on each visit. ~10-20 MB PSS creep per globe cycle: POST_MVP follow-up.
- Photo add timing in release APK not measured yet (needs developer gallery). First add once showed an unlogged error.
- Phone locked or no adb device: ask the developer; never unlock. TalkBack never tested (needs the developer).
- Phone DB holds some of the developer's own marks.
- Phone has versionCode 2001: debug installs need `--build-number=2001`. Full `flutter test` can flake 2 timing tests under load; use `-j 2`.
- route3d `legLine` fix: restore from tag `pre-glass-theme-removal` in M5.

## Ticket Board (open only)
<!-- T-NNN | title | STATUS | owner-agent | note -->
- T-044 | 3D models, all peaks | BACKLOG | - | future milestone; developer go-ahead first
- T-042 | Photo carousel clipped peek + circular loop | BACKLOG | - | ui, designer codes; independent of M2
- T-043 | Peak pin tap + cluster size bugs | TESTING | - | code + tests OK; waits for phone (device check)

## External steps (developer does)
- ES1-ES10 done (8 migrations live, 2026-12-12). Still todo: test delete on a throwaway account.
- ES11 todo: create release keystore (keytool) + android/key.properties (storeFile, storePassword, keyAlias, keyPassword; storeFile path relative to android/); until then release APK uses debug key. Tester APK: `flutter build apk --release --split-per-abi --dart-define-from-file=env.local.json`, share arm64 file as `jathra-beta.apk`.
- ES13 todo (not blocking M2): check Mapbox free MAU on the account (research says 25k, D17/D18 assume 100).
- ES12 todo: publish privacy policy + terms (docs/legal/) after legal check; share APK link with 12+ testers (D6).

## Design references
- AllTrails, Strava, Google Earth, Apple HIG; glass refs in wayfinder/glass-redesign/.

## Wayfinder map
- wayfinder/glass-redesign/MAP.md: DONE.
- wayfinder/mountains/MAP.md: DONE (M2 Mountains, D-001..D-012).

## Milestone log
- M0 | 2026-12-01 | stack proven; GO WITH CONDITIONS (D18).
- Glass redesign | 2026-12-04 | T-022..T-030 done.
- M1 MVP | 2026-12-05 | guest logging, email+Google sign-in, offline sync, private photos, export, account delete, release APK (debug key until ES11). Milestone review PASS.
- M2 Mountains | 2026-12-12 | peaks, challenges, climbs + sync, climb photos, reports, map pins, summit stats, 3D test peaks. Milestone review PASS.

## Deferred Recommendations
- Full list: docs/context-archive-2026-12-04.md. Open: Locate button; globe PSS creep; release photo add timing; export profiles row + entitlements (T-013); before public release: developer checks 70 GeoNames-only MY heights + Inas, Bintang False, Pagon Periok, Dayang Endah, Mount Alab vs Peakbagger/JUPEM (tool/geo/peaks_fixes.json only; T-032); "Corno di Nibbio" (ITA) height 2 m is wrong. M5 start: spike to replace Mapbox with MapLibre globe + 3D on free OpenFreeMap (PLAN_OVERVIEW §12).
