# PROJECT_CONTEXT
<!-- OWNER: The CEO only. Other agents READ this file. They never edit it. -->
<!-- Written in ASD-STE100. Full spec: PLAN_OVERVIEW.md (requirement IDs: GEO, CITY, MTN, PHO, SOC, TRIP, TL, ENT, SAFE, NFR). -->

## Goal
A mobile app for travellers and hikers. Users colour a world map, log mountains, attach photos, show trip routes, and compare with friends. Free to download. Premium subscription later. Working title: "Travel & Summit Tracker" (name is OPEN).

## MVP
MVP = M0 (prototype) + M1 (core). Android only.
- M0: prove the risky parts. Map provider, globe, country colours, area shapes (Malaysia), 3D route, Timeline parsers. End with a go/no-go report on the stack.
- M1: guest mode, country logging (GEO-01..06), sign-in (email + Google), offline sync, private photos, data export, account deletion, beta APK.
- Out of MVP (POST_MVP): M2 Mountains, M3 Friends, M4 Premium and city view, M5 Timeline UI and 3D replay, all iOS work, Apple sign-in, paywall.

## Stack & Constraints
- Stack (PROPOSED, M0 is the proof gate): Flutter, Supabase (Postgres, auth, storage), Mapbox Maps SDK (fallback MapLibre with free tiles), RevenueCat (M4), local database with sync.
- Screenshot command: `node scripts/shot-device.mjs android .shots <name>` (needs emulator or phone connected; external step)
- Platform: Android only now. Keep code platform-neutral so iOS can be added later.
- Budget: ZERO. Free tiers only. Flag every paid step to the developer before it happens.
- Dev machine: Windows 11. Flutter, Dart and Android SDK are NOT installed yet. Node and git are installed.
- Devices: Android phone for tests. iPhone and iPad exist but cannot run builds (no Mac, no Apple account).
- Never commit secrets or personal location files. Use made-up fixtures.

## Milestone log
<!-- M0 | YYYY-MM-DD | what works (one line). The CEO adds a line when a milestone ends. -->
- Glass redesign | 2026-12-04 | T-022..T-029 DONE: glass UI, green map, filters, share card, bulk pick, Lived-as-Been. Next MVP: T-011 (sign-in, sync), T-014 (beta APK).

## Wayfinder map
<!-- Path of the active map, e.g. wayfinder/<effort>/MAP.md. Empty if wayfinder is not in use. -->
- `wayfinder/glass-redesign/MAP.md` (2026-12-03): DONE. All 6 decisions closed; build tickets T-022..T-026.

## Decisions (settled in grilling)
- D1: MVP = M0 + M1. M2-M5 and iOS are POST_MVP.
- D2: Android only until budget exists. iOS Timeline format is tested on fixture files only.
- D3: Guest use: logging countries and mountains needs no sign-in. Friends, profile visits and Premium purchase need sign-in.
- D4: Guest data stays on the phone. It syncs after sign-in. Soft "back up" prompt after 10 entries, with "not now".
- D5: Sign-in in M1: email and Google. Apple sign-in comes with iOS.
- D6: Beta: APK link, at least 12 testers. Play Store later.
- D7: Missing city data: draw rough believable shapes in the correct place (Voronoi cells from GeoNames points, clipped to the country). Show "approximate" note. Stable IDs. M4 task. Test one small country in M0.
- D8: Free backend: keep plan limits in server config. Use low values for beta. Strong image compression. Storage guard.
- D9: Map provider: test Mapbox first. Use MapLibre if Mapbox needs a card.
- D10: Premium: no purchases until M4. Use a manual plan switch for tests. No paywall in M1.
- D11: Design: follow Apple HIG principles (clarity, hierarchy, safe areas, touch targets, motion, accessibility, dark mode). Custom look. Inter font (SF licence does not cover Android). Keep Android behaviour (back gesture, share sheet).
- D12: Local git repo only. No remote yet.
- D13: Fallback for countries with no usable local areas = D7.
- D15: Area data licence: geoBoundaries Malaysia ADM2 is CC BY 3.0 (accepted 2026-11-29, credit line in app). Brunei ADM0 is Public Domain. Area IDs are a hash of name + rounded centroid (shapeIDs are not stable). Legal check before public release.
- D16: Mapbox: free tier, no card, 100 MAU hard cap (12 testers fit). The own-drawn map (T-016) was dropped (not accurate, too costly). The MapLibre demo style was dropped (multi-colour); MapLibre returns with our own style (T-017). Keep the map interface thin.
- D17 (2026-11-30, supersedes the "Mapbox only" part of D16): FLAT map = MapLibre with our own style (offline, no user cap, fastest: p90 4.6 ms). GLOBE = Mapbox (the only option with a globe on Android). The globe screen is the only place that starts the Mapbox SDK, so only users who open the globe count towards the 100 MAU cap. Rule for M1: marks (statuses) must be one shared state, not per provider (today they reset when the provider switches). 3D terrain route (T-005) stays on Mapbox. Districts (T-004 Part B) go on the flat MapLibre map first. Mapbox fill is still 110m: decide later whether to use 50m on the globe too.
- D18 (2026-12-01, M0 report T-007): KEEP the stack (Flutter, Supabase, Mapbox for globe and 3D, MapLibre flat, RevenueCat, local DB). The unmet M0 gate is ACCEPTED: iOS waived (D2), real Timeline import moved to M5; the real Android Timeline export is needed before M5 (private, never in git). Mapbox: stay under 100 MAU for the beta; decide about a card before the public release. Globe fill: switch to 50m if it does not match the basemap (it does not: T-019). Codes for Kosovo, North Cyprus, Somaliland and two territories (KOS, CYN, SOL, IOA, ATC): decide in T-009. M1 starts; T-008 waits for the Supabase account (ES4).
- D19 (2026-12-01, T-009): default country total is 197 = 193 UN members + Vatican + Palestine + Taiwan (TWN) + Kosovo (KOS). Northern Cyprus (CYN), Somaliland (SOL), Indian Ocean Territories (IOA), Ashmore and Cartier (ATC) and other territories count only with the "include territories" switch. Antarctica is not in the total. Ids are kept forever. Local DB: drift (SQLite), `dirty` flag + soft delete for sync (T-011). Guest back-up prompt: at 10 entries, then again after each 10 more after "not now".
- D20 (2026-12-03, grilling): redesign to a dark liquid-glass style (developer's Instagram references); dark only (light theme, theme switch and T-015 transition go); whole app; font Outfit (OFL, 200-500) replaces Inter (D11 font part superseded); bottom glass pill (3 tabs) + round glass map buttons; Phosphor light icons; third map look = dark green/grey terrain on MapLibre (bundled NASA/NE raster + Mapterhorn hillshade). Built inside the MVP before T-014. Details: `wayfinder/glass-redesign/MAP.md`.
- D14: Still OPEN (not blocking MVP; app name settled 2026-12-04: "Jathra"; logo = glass য, assets/brand/, temporary, developer will change it later; rebuild via scripts/brand/): lifetime purchase, free Timeline trip vs 3 trips, free view of Premium friend's city view, challenge list rules, summit rule, equal-height rank rule, trip visibility levels, minimum age (PROPOSED 13, legal check before public release), Year in review milestone.

## Design references
- AllTrails: mountain pages, photo galleries, route maps.
- Strava: stats, share cards, year in review.
- Google Earth: globe feel, map-first layout.
- Apple HIG: https://developer.apple.com/design/human-interface-guidelines

## Design system
- NEW (D20, approved 2026-12-03): dark liquid glass, Outfit, Phosphor Light, concentric radii. Spec `wayfinder/glass-redesign/SPEC.md`; summary in PLAN_OVERVIEW §8 "Visual design". Built in T-022; the T-002 notes below are replaced by it.
- Code (T-022): tokens `lib/design/tokens/glass_tokens.dart`; glass `lib/design/glass/glass.dart` + `shaders/glass.frag` (null program = frosted fallback). Old token files (AppColors, AppType, Space, Radii) are removed (T-025); `buildTheme()` has no parameter.
- Glass rules: never put Opacity, ImageFiltered or an overscroll stretch above a Glass (offscreen layer = black backdrop). No per-item RepaintBoundary behind Glass. App scroll: overscroll off, clamping. During a route transition, shader glass draws the frosted body (T-023). The shell Scaffold has `resizeToAvoidBottomInset: false` so the map never resizes with the keyboard.
- T-025: open sheets with `showGlassSheet` (300/200 ms slide, no dim, lifts with the keyboard). T-030: no X; header drag (numbers in `SheetMotion`), fling, real map tap, Back and TalkBack dismiss close it. Map sheets only (`passThroughTaps: true`: country, Map style): pans and pinches pass to the map; other sheets keep a clear barrier. Dialogs: Cancel first with autofocus, then the destructive action. Snacks: floating, bgRaised, above the pill (theme). Shell dim over the map is 65%. GlassEntrance waits until TickerMode is on.
- Light theme, ThemeSwitch, ShatterTransition, Inter, debug screens and route3d removed (tag `pre-glass-theme-removal`; route3d `legLine` fix: restore from the tag in M5).

## Conventions
- Env (PowerShell): JAVA_HOME, ANDROID_HOME=C:\dev\android-sdk, and Path with C:\dev\flutter\bin and platform-tools are set for the user. Open a new terminal to load them.
- Flutter 3.50.1 at C:\dev\flutter. JDK 17. Android SDK 36, build-tools 36.0.0, NDK 28.2.13676358. App: "Jathra", app id `com.jathra.app` (2026-12-04, set before ES5). Dart package name stays `summit_tracker`.
- Test command: `flutter test`; DB tests: `npm --prefix supabase/tests test` (PGlite, no Docker)
- Lint command: `flutter analyze`
- Build command: `flutter build apk --debug` (first build about 4 min)
- `scripts/check.mjs` exits 2 (no package.json). Run the three commands above instead.
- Quality gate: `node scripts/check.mjs`
- Generated DB code: `dart run build_runner build --delete-conflicting-outputs` (drift; commit `*.g.dart` and `drift_schemas/`). Country list: `node scripts/build_countries.mjs` (deterministic). Area data scripts: `node --test tool/geo/*.test.mjs`. Never run `dart format` on the project.

## Ticket Board
<!-- T-NNN | title | STATUS | owner-agent | note -->
- T-001 | Toolchain setup | DONE | ceo | 2026-11-29. Runs on S24+.
- T-002 | Design system and base components | DONE | ceo | 2026-11-29. 21 tests.
- T-003 | M0 map provider test | DONE | ceo | 2026-11-29. 138 tests. Mapbox picked (D16). Mapbox p90 raster 7.9-9.0 ms on S24+.
- T-004 | M0 Malaysia areas and rough shapes | DONE | ceo | 2026-11-30. 179 tests. Areas clipped to NE 50m land, gaps filled, missed islands kept (extras). MYS 159 districts, BRN 297 rough cells. Load under 120 ms.
- T-018 | M1 legacy area IDs (auto legacy_ids) | DONE | ceo | 2026-11-30. 200 Dart tests, node 24. Matcher untuned on real upstream data; fetch_adm2.mjs not run end to end.
- T-005 | M0 3D terrain route | DONE | ceo | 2026-12-01. 208 tests. Terrain + hillshade + route + replay on Mapbox. Raster p90 4.6-8.0 ms, UI p90 up to 13 ms (idle). Video: possible by screen record. RAM page-bound. Usage page not read yet.
- T-006 | M0 Timeline parsers | DONE | ceo | 2026-11-29. 52 tests. iOS shape is a guess. Android shape not checked on a real export.
- T-007 | M0 report: stack go/no-go | DONE | ceo | 2026-12-01. Report: GO WITH CONDITIONS; M0 gate NOT MET (no trip imported and shown, iOS untested): accepted by the developer. Stack kept (D18).
- T-008 | M1 database schema and access rules | DONE | ceo | 2026-12-04. 3 migrations live; DB tests `npm --prefix supabase/tests test` 59/59 (PGlite).
- T-009 | M1 local database and guest mode | DONE | ceo | 2026-12-01. 267 tests. drift local DB, guest mode, 197 countries (D19), phone smoke PASS. Notes in the ticket for T-010, T-011, T-013.
- T-019 | M1 Mapbox globe fill: 50m shapes | DONE | ceo | 2026-12-01. 207 tests. Globe and flat Mapbox use NE 50m (2.27 MB prepared). Load 1.4-1.65 s cold. Globe idle p90 9.8 ms (110m was 9.7): device drift; baseline now about 9.8.
- T-010 | M1 country logging and stats | DONE | ceo | 2026-12-02. Part a of 3: shell, shared marks (D17), tap, country sheet. 306 tests. Flat map: no rotate/tilt. Globe pole: small pale disc (accepted shortcut). Memory about 900 MB after the globe (risk for T-014). First real app screen (the "vision version").
- T-020 | M1 search, stats, settings (country logging part b) | DONE | ceo | 2026-12-03. 341 tests. Search, stats tab, settings tab, credits, delete all. 3 fix loops (screenshots, old timing tests got a warm-up). Shots: `.shots/t20_*.png` (`flutter test test/app/t020_shots_test.dart --dart-define=SHOTS=true`).
- T-021 | M1 quick pick, share image, back-up banner (part c) | DONE | ceo | 2026-12-03. 379 tests. Quick pick, share image (share_plus 13.3.1), back-up banner. AppScope moved above the Navigator.
- T-022 | M1 glass design system foundation | DONE 2026-12-03 | - | ui, high. Tag `pre-glass-theme-removal` keeps the removed code.
- T-023 | M1 map screen and navigation (glass pill, map buttons, fills by zoom) | DONE 2026-12-04 | - | ui, high. 3 fix loops. Live map files now in `lib/app/map/`.
- T-024 | M1 green map (Moss, map choice sheet) | DONE | ceo | 2026-12-04.
- T-025 | M1 screens restyle | DONE | ceo | 2026-12-04.
- T-026 | M1 share card in glass style (solid fills, tiny-country dots, centres fallback) | DONE | ceo | 2026-12-04.
- T-027 | M1 status filters (map legend chips; share filter default Been + Lived) | DONE | ceo | 2026-12-04. Chips in lib/app/map; lib/design has no app imports.
- T-028 | M1 bulk pick again (Settings row "Add countries in bulk") | DONE | ceo | 2026-12-04.
- T-029 | M1 Lived hidden -> shows as Been; no map small-country dots | DONE | ceo | 2026-12-04.
- T-030 | M1 country sheet drag (no X, follow finger, snap back, drag/fling/map-tap close) | DONE | ceo | 2026-12-04. All sheets drag; map sheets pass map taps through (800 ms quiet).
- T-011 | M1 sign-in and offline sync | PLANNING | - | tdd, high. After T-022 and T-025 (glass style).
- T-012 | M1 private photos | BACKLOG | - | ui, tdd
- T-013 | M1 export and account deletion | BACKLOG | - | ui, tdd
- T-014 | M1 beta APK release | BACKLOG | - | After T-026 (glass redesign) and T-011-T-013.
- T-017 | M0 MapLibre custom style (second provider) | DONE | ceo | 2026-11-30. 147 tests. Flat map = MapLibre with own style (D17). Raster p90 4.6 ms on S24+.
- T-016 | M0 own-drawn map spike (hybrid) | CANCELLED | ceo | 2026-11-29. Developer dropped it (not accurate, too costly). Code deleted. ui, high. Rollback: git tag checkpoint-mapbox-m0.
- T-015 | Theme switch, glass-shatter transition | DONE | ceo | 2026-11-29. 32 tests. Raster p90 4 ms on S24+. Concept changed 3 times.

## RESUME HERE (handoff written 2026-12-02, after T-010)
- Done: M0 complete (T-001..T-007, T-015, T-017, T-018, T-019; T-016 cancelled; M0 gate NOT MET but accepted, D18). M1 so far: T-009 (local DB, guest mode) and T-010 (first real app: map home, shared marks flat/globe, country sheet) DONE. All agents stopped.
- Update 2026-12-03: T-020 and T-021 DONE. Glass redesign map DONE (`wayfinder/glass-redesign/MAP.md`, spec `wayfinder/glass-redesign/SPEC.md`). Checkpoint tag `checkpoint-t021-done`. Next: write T-022..T-026 (glass redesign) from D-006, then T-022. Prototypes (git-ignored) in `wayfinder/glass-redesign/proto/` hold the shader, components and green map tools to copy from.
- Old next (done): T-021 (quick pick, share image with `share_plus`, back-up banner). T-008 is now free (ES4 done 2026-12-03). T-011 still needs ES5 (Google Cloud). Then T-012, T-013, T-014 (T-014 must depend on T-020: credits + `showLicensePage`).
- Read first: this file, `LESSONS.md`, the T-020 ticket. T-010 ticket only if T-020 needs its notes (Plan has the shared T-010/T-020/T-021 design; `lib/app/` holds the shell, map tab, sheet, bootstrap).
- Watch out: memory about 900 MB after the globe (dispose-globe mitigation for T-014); globe pole pale disc accepted (shortcut comment); no agent may run `dart format` on the project; `safeError` for every error log (no personal data in logs); TalkBack never tested (needs the developer); the phone DB holds test marks (some are the developer's own).
- Git: latest tag `checkpoint-t010-done` (commit 722d377: M0 done, T-009, T-010, T-019, CLAUDE.md rules). Only this note edit comes after it. Never commit `.shots$1.png` or env.local.json.
- Phone: if adb shows no device or the screen is locked, ask the developer; never try to unlock. Never print env.local.json (Mapbox pk. token). Tickets: edit only with the Edit tool.

## External steps (developer does)
<!-- ES1 | what | needed by tickets | todo/done -->
- ES1 | Start Android emulator or connect phone with USB debugging (for screenshots) | UI tickets | done (2026-12-03; S24+ on adb). Note: the adb device is SM-S918B (Galaxy S23 Ultra), serial R5CW22W65RF; older "S24+" lines mean this phone.
- ES2 | Mapbox public token (pk.) saved in env.local.json (git-ignored). Mapbox account done, no card asked. | T-003 | done (pk. token present)
- ES3 | Mapbox secret token (sk., DOWNLOADS:READ) in C:\Users\User\.gradle\gradle.properties, only if the build gives 401 | T-003 | not needed (no 401)
- ES4 | Supabase account (free plan, region Southeast Asia (Singapore)), project created; in env.local.json add `"SUPABASE_URL"` (https://<ref>.supabase.co) and `"SUPABASE_ANON_KEY"` (the public anon or publishable key; NEVER the service_role or secret key); DB password kept in the developer's password manager, not in the project (developer creates; CEO never creates accounts; never paste keys in chat) | T-008, T-011 | done (2026-12-03; key is publishable, file git-ignored)
- ES5 | Google Cloud project and OAuth client for Google sign-in (check if a card is required; stop if yes) | T-011 | done (2026-12-04, wizard; GOOGLE_WEB_CLIENT_ID in env.local.json)
- ES6 | Read the Mapbox account usage page: do terrain tile requests show up? Developer said "not checked yet" (2026-12-01) | M0 report open item | done (2026-12-04: usage page shows only "Maps SDKs for Mobile" MAU, 3 of 100; no separate terrain metric)
- ES7 | Supabase dashboard: Authentication > Sign In / Providers > Email: turn OFF "Confirm email" (developer decision 2026-12-04, beta only; real SMTP + domain before public release) | T-011 | done (2026-12-04, wizard)
- ES8 | Push the T-008 migrations to the hosted Supabase project (`npx supabase login`, `npx supabase link --project-ref <ref>` + DB password, `npx supabase db push`; or paste the 3 SQL files in name order in the SQL editor) | T-008, T-011 | done (2026-12-04; 3 migrations live, checked with `supabase migration list --remote`)

## Open Questions / Risks
- Accounts the developer must create (free): Supabase, Mapbox (check card rule), Google Cloud (Google sign-in). The CEO never creates accounts.
- Free tier limits may break sync or storage. See D8.

## Deferred Recommendations
- 2026-12-04 small items: Greenland/Antarctica still the lightest land (darken more?); share card Singapore dot covers part of Malaysia; glass dialog lets text behind show through; a sheet opened from search leaves the country under the sheet; unneeded single-tap guard in maplibre_probe.dart + missing `{been, lived}` filterMarks test.
- T-023 (2026-12-04, developer): Locate button ships disabled. Later ticket: `geolocator`, coarse permission, one fix, no dot, never stored or logged.
- T-020 (POST_MVP): ThemeSwitch shows "Sys..." at 200% text. Wrap the label or show icons only at a large text scale.
- T-005 (for M5 real flights): fix `legLine` in `lib/m0/route3d/route_data.dart` (about lines 209-213): a flight leg with 3 or more points crossing 180 gets a 360-degree jump at segment joins; carry the last unwrapped longitude forward (about 5 lines + 1 test). Minor: the "Terrain tiles are slow" note shows during replay B while terrain is visible; the theme test (`route3d_page_test.dart` line 263) tests a copy of the demo-screen code; hike line can hide behind the summit at pitch 60/75; the map renders at idle (battery cost unmeasured).
- T-004 Part A (decide at Part B check-in): auto-fill `legacy_ids` in fetch_adm2.mjs (about 40 lines + 1 test). Minor: stream size cap in common.mjs, fetchDate in BRN sites asset, missing BRN_vor sha, doubled .gitignore block, add "simplified" to MYS credit, test JS fnv1a equals Dart areaId, S24+ load time.
- T-015: lite mode never turns on by itself (no weak-phone test). Old overlay snaps away on a tap during a run. Capture frame has a 28-31 ms build spike (hidden by overlay). System dark-mode toggle while app runs not tested.
- T-002: align helper text, error text and text buttons flush left (now 16 dp indent). Spinner faint in light mode. No tests for focus ring, hover, reduce-motion, fullWidth button.

## Changelog (latest 10 only)
- 2026-12-04 (developer away, CEO decision): dialog buttons Cancel first with autofocus, then the destructive action (PLAN_OVERVIEW line 166). SPEC §6 to match. Developer may reverse.
- 2026-12-04: T-023 DONE (glass pill shell, map buttons, fills by zoom, small-country dots, white borders, globe TLHC_VD). Locate disabled by developer choice. T-027 status filters added. Small fixes deferred to T-025.
- 2026-12-03: T-022 DONE (glass tokens, shader, 15 components; light theme and Inter removed). Open: dialog button order (Cancel first vs Delete first).
- 2026-12-03: T-021 DONE. Glass redesign map DONE (D20): Outfit, own glass shader, bottom pill, green Moss map, status fills by zoom. Tickets T-022..T-026 before T-014. Checkpoint tag `checkpoint-t021-done`.
- 2026-12-03: Small task: country search ignores Latin accents (`fold()` in `lib/app/search/country_search.dart`; "Cote" finds "Côte d'Ivoire"). 1 new test.
- 2026-12-03: T-020 DONE. Search, stats, settings, credits, delete all. Next: T-021 (quick pick, share image, back-up banner). T-008 is free.
- 2026-12-02: T-010 DONE. First real app: map home, shared marks flat/globe, country sheet. Error logs are private (safeError). Next: T-020 (search, stats, settings).
- 2026-12-01: T-009 DONE. Local DB (drift) and guest mode. T-019 DONE (globe fill 50m). Next: T-010 (country logging screen). T-008 waits for the Supabase account (ES4).
- 2026-12-01: T-007 DONE. M0 report: GO WITH CONDITIONS, gate NOT MET but accepted. Stack kept (D18). M1 starts: T-009 and T-019 now; T-008 waits for the Supabase account (ES4).
- 2026-12-01: T-005 DONE. 3D terrain route on Mapbox (4 device rounds). Next: T-007 (M0 go/no-go report). Mapbox usage page still to read.
- 2026-11-30: T-018 DONE. Automatic old-to-new area ID map (`legacy_ids`) when area data updates (CITY-08). T-005 device re-test waits for an unlocked phone.
- 2026-11-30: T-004 DONE. Areas on the flat MapLibre map; edges equal the NE 50m shape; missed islands kept as land-coloured extras (developer rule). T-018 (legacy IDs) created.
- 2026-11-30: T-017 DONE. Flat map = MapLibre with own style (offline, no cap). Globe = Mapbox (D17).
- 2026-11-29: T-003 DONE. Mapbox picked for beta (D16). Own-drawn map spike T-016 started. Checkpoint tag `checkpoint-mapbox-m0`.
- 2026-11-29: T-006 DONE. Timeline parsers (Android, iOS guess) in lib/timeline/. Old Takeout formats unsupported.
- 2026-11-29: T-015 DONE. Theme switch with glass-shatter transition (symbiote tar dropped).
- 2026-11-29: T-001 DONE. Flutter, Android SDK, git installed. App runs on S24+.
- 2026-11-29: T-002 DONE. Developer asked for symbiote theme transition: T-015 created.
- 2026-11-29: Grilling done. Roadmap approved. Tickets T-001..T-014 created.









