# PROJECT_CONTEXT
<!-- State ledger: what is true NOW. Max ~80 lines. Terse. Replace facts, do not append. No history: git, ticket files, docs/context-archive-2026-12-04.md. -->
<!-- Full spec: PLAN_OVERVIEW.md (IDs: GEO, CITY, MTN, PHO, SOC, TRIP, TL, ENT, SAFE, NFR). -->

## Current
- M1 MVP + M2 Mountains DONE (see Milestone log). Beta ES11, ES12 still open (developer, parallel).
- M3 Friends DONE 2026-12-13 (T-045..T-052, review PASS). Waits: checkpoint commit (developer yes), ES19 push, phone check. Next: M4 (no tickets -> `ceo-intake`). The M3 no-approval rule ended with M3.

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
- Friends (T-045): lib/social/profile_remote.dart + lib/app/friends/. profiles.age_confirmed_at set only by rpc confirm_age(); username trigger (age_not_confirmed, username_blocked; private.blocked_words).
- Friend requests (T-046): lib/social/friends_remote.dart. rpcs send_friend_request (20/24h), accept_friend_request, remove_friend, list_friends; no direct friendship writes; 'link' visibility closed; client cannot clear username.
- Safety (T-047): rpcs block_user, unblock_user, list_blocked, report_user (10/24h, also blocks), export_social. EVERY friend-visible read in T-048..T-052 must use `private.can_view_profile((select auth.uid()), owner_col)` (covers block + suspension). reports.item_type CHECK only 'user' (T-050 adds 'photo' by drop+add). mod_* rpcs are service_role only; script `node tool/moderation/mod.mjs reports|remove|dismiss|suspend|unsuspend|purge`. Support email: lib/app/support.dart.
- Friend profile (T-048): rpc friend_profile(owner) -> {username, countries|null, summits|null, wishlist|null}; profiles.hide_map/hide_summits; profiles SELECT own row only (read others via rpc). UI lib/app/friends/friend_profile_view.dart; SwitchRow in lib/design/components/.
- Compare (T-049): lib/app/friends/friend_compare_{screen,view}.dart; uses the loaded FriendProfile + local repo; flat MapLibre map, Both mode reuses been/lived/wishlist styles as shared/only-you/only-them.
- QR add (T-051): payload `jathra:u:<username>` (lib/app/friends/friend_qr*.dart) -> confirm -> same send_friend_request path. mobile_scanner (unbundled ML Kit: model may download at first scan, needs Play Services; device scan never tried) + qr_flutter.
- Leaderboard (T-052): rpc leaderboard() (self + friends; null = hidden; countries = 197 default, 45-code exclude list in SQL mirrors countries.v1.json); UI lib/app/friends/friend_leaderboard_view.dart.
- Supabase: all migrations live through T-047 (20261215000100); 20261216000100 (T-048), 20261217000100 (T-050), 20261218000100 (T-052), 20261219000100 (M3 review fixes) NOT live (ES19) (T-045 username/age; T-008, T-012 photos, T-013 rpc delete_account, T-037 climb photos, T-038 peak_reports (insert-only, 10/day), T-034 climbs + peak_wishlist: owner RLS, CHECKs route<=200 partners<=300 notes<=2000, FK cascade). Push new ones: `npx supabase db push --remote --yes` only after the developer says yes.
- Photos (T-012): online-only, sign-in required, not in drift. Table public.photos (T-050: visibility private|friends, friends SELECT shared rows+objects via private.photo_visible, so own-list queries MUST filter user_id; rpc report_photo; migration 20261217000100 not pushed (ES19 queue); limit trigger P0001 photo_limit_total/photo_limit_place/photo_too_large). Private bucket 'photos' (path `<uid>/<id>.jpg`, `_t.jpg` thumb, 400 KB, jpeg). Signed URLs only. Row delete needs objects removed first. Keys in env.local.json (git-ignored): SUPABASE_URL, SUPABASE_ANON_KEY (publishable only), GOOGLE_WEB_CLIENT_ID, Mapbox pk.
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
- D14 OPEN (not blocking): lifetime purchase, trip limits, challenge/summit/rank rules, logo is temporary.
- M3 Friends: spec PLAN_OVERVIEW §6 "M3 spec" (2026-12-12). Min age 13 (closes that part of D14).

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
- ES14 todo (before release, T-047 uses placeholder): create a support email for reports.
- ES15 todo (phone check, not blocking): create a second test account.
- ES16 done: 20261214000100_m3_friend_requests.sql pushed (developer approved in T-046 chat).
- ES17 done: 20261215000100_m3_block_report.sql pushed (developer approved in T-047 chat). Remote up to date.
- ES19 todo (not blocking build/test): live push of 20261216000100_m3_friend_profile.sql DENIED by auto-mode permission check (T-048). Developer runs `npx supabase db push --remote --yes` or allows it. Agents must not work around. Do it before any app build with T-048 code (Friends fails without it). Later M3 migrations queue behind it (now also 20261217000100 T-050, 20261218000100 T-052, 20261219000100 M3 review fixes; after that push, no pre-T-050 app build may stay in use: it lists friends' shared photos as own).
- ES18 todo: put the Supabase secret key in env JATHRA_MOD_KEY or tool/moderation/mod.local.json {"key"}; run `node tool/moderation/mod.mjs purge` monthly (PRIVACY promises 12-month removal). Key header never tried live.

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
- M3 Friends | 2026-12-13 | username, requests, QR, block/report/moderation, friend profile, compare, photo sharing, leaderboard. Milestone review PASS. No phone check.

## Deferred Recommendations
- Full list: docs/context-archive-2026-12-04.md. Open: Locate button; globe PSS creep; release photo add timing; export profiles row + entitlements (T-013); before public release: developer checks 70 GeoNames-only MY heights + Inas, Bintang False, Pagon Periok, Dayang Endah, Mount Alab vs Peakbagger/JUPEM (tool/geo/peaks_fixes.json only; T-032); "Corno di Nibbio" (ITA) height 2 m is wrong. M5 start: spike to replace Mapbox with MapLibre globe + 3D on free OpenFreeMap (PLAN_OVERVIEW §12).
