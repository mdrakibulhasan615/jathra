# PROJECT_CONTEXT
<!-- State ledger: what is true NOW. Max ~80 lines. Terse. Replace facts, do not append. No history: git, ticket files, docs/context-archive-2026-12-04.md. -->
<!-- Full spec: PLAN_OVERVIEW.md (IDs: GEO, CITY, MTN, PHO, SOC, TRIP, TL, ENT, SAFE, NFR). -->

## Current
- Milestone: M1 (MVP) DONE 2026-12-05. No open tickets.
- Next: developer gate (MVP rule): change MVP, or start POST_MVP (M2 Mountains, needs ceo-intake). Beta external steps ES11, ES12 first. See HANDOFF.md.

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
- drift codegen: `dart run build_runner build --delete-conflicting-outputs` (commit `*.g.dart`, `drift_schemas/`). Countries: `node scripts/build_countries.mjs`. Geo: `node --test tool/geo/*.test.mjs`.

## Contracts (active)
- Supabase: 5 migrations live (T-008, T-012 photos, T-013 rpc delete_account). Push new ones: `npx supabase db push --remote --yes` only after the developer says yes.
- Photos (T-012): online-only, sign-in required, not in drift. Table public.photos (owner-only RLS, limit trigger P0001 photo_limit_total/photo_limit_place/photo_too_large). Private bucket 'photos' (path `<uid>/<id>.jpg`, `_t.jpg` thumb, 400 KB, jpeg). Signed URLs only. Row delete needs objects removed first. Keys in env.local.json (git-ignored): SUPABASE_URL, SUPABASE_ANON_KEY (publishable only), GOOGLE_WEB_CLIENT_ID, Mapbox pk.
- Email sign-in: "Confirm email" OFF (beta only; real SMTP + domain before public release).
- Local DB: `dirty` flag + soft delete for sync (T-011).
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
- route3d `legLine` fix: restore from tag `pre-glass-theme-removal` in M5.

## Ticket Board (open only)
<!-- T-NNN | title | STATUS | owner-agent | note -->
- (none open; M1 close-out next)

## External steps (developer does)
- ES1-ES9 done (device, Mapbox, Supabase, Google OAuth, 4 migrations pushed).
- ES10 done (5 migrations live, checked 2026-12-05). Still todo: test delete on a throwaway account.
- ES11 todo: create release keystore (keytool) + android/key.properties (storeFile, storePassword, keyAlias, keyPassword; storeFile path relative to android/); until then release APK uses debug key. Tester APK: `flutter build apk --release --split-per-abi --dart-define-from-file=env.local.json`, share arm64 file as `jathra-beta.apk`.
- ES12 todo: publish privacy policy + terms (docs/legal/) after legal check; share APK link with 12+ testers (D6).

## Design references
- AllTrails, Strava, Google Earth, Apple HIG; glass refs in wayfinder/glass-redesign/.

## Wayfinder map
- wayfinder/glass-redesign/MAP.md: DONE.

## Milestone log
- M0 | 2026-12-01 | stack proven; GO WITH CONDITIONS (D18).
- Glass redesign | 2026-12-04 | T-022..T-030 done.
- M1 MVP | 2026-12-05 | guest logging, email+Google sign-in, offline sync, private photos, export, account delete, release APK (debug key until ES11). Milestone review PASS.

## Deferred Recommendations
- Full list: docs/context-archive-2026-12-04.md ("Deferred Recommendations"). Open for MVP: Locate button (geolocator, coarse, no storage).
- M1 review: AndroidManifest `android:allowBackup="false"` (or dataExtractionRules excluding drift DB + Supabase session prefs). 1 line + device check; Reviewer area (sessions). Do before sharing the APK widely.
- T-014: globe ~10-20 MB PSS creep per visit; release APK photo add timing.
- T-013: export profiles row + entitlements plan when signed in (once profiles are written).
