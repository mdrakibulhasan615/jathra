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

## Wayfinder map
<!-- Path of the active map, e.g. wayfinder/<effort>/MAP.md. Empty if wayfinder is not in use. -->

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
- D14: Still OPEN (not blocking MVP): app name, lifetime purchase, free Timeline trip vs 3 trips, free view of Premium friend's city view, challenge list rules, summit rule, equal-height rank rule, trip visibility levels, minimum age (PROPOSED 13, legal check before public release), Year in review milestone.

## Design references
- AllTrails: mountain pages, photo galleries, route maps.
- Strava: stats, share cards, year in review.
- Google Earth: globe feel, map-first layout.
- Apple HIG: https://developer.apple.com/design/human-interface-guidelines

## Design system (T-002 spec in the ticket; approved 2026-11-29)
- Style: flat, minimal, calm, map-first. Inter 400/500/600 (bundled, about 1 MB). Material Symbols Rounded. Accent is neutral ink, so status colours are the only chroma.
- Status (light / dark): Been #0072B2 / #56B4E9 check_circle solid. Lived #007A5A / #2FC79A home hatch. Wishlist #B35F00 / #E69F00 star dots. Unmarked #6B7280 / #8A93A3 no icon.
- Contrast >= 4.34:1 for every status colour. Tap target 48. Motion 120/200/300 ms, 0 with reduce-motion.

## Conventions
- Env (PowerShell): JAVA_HOME, ANDROID_HOME=C:\dev\android-sdk, and Path with C:\dev\flutter\bin and platform-tools are set for the user. Open a new terminal to load them.
- Flutter 3.50.1 at C:\dev\flutter. JDK 17. Android SDK 36, build-tools 36.0.0, NDK 28.2.13676358. Package: summit_tracker (com.example is a placeholder).
- Test command: `flutter test`
- Lint command: `flutter analyze`
- Build command: `flutter build apk --debug` (first build about 4 min)
- `scripts/check.mjs` exits 2 (no package.json). Run the three commands above instead.
- Quality gate: `node scripts/check.mjs`

## Ticket Board
<!-- T-NNN | title | STATUS | owner-agent | note -->
- T-001 | Toolchain setup | DONE | ceo | 2026-11-29. Runs on S24+.
- T-002 | Design system and base components | DONE | ceo | 2026-11-29. 21 tests.
- T-003 | M0 map provider test | DONE | ceo | 2026-11-29. 138 tests. Mapbox picked (D16). Mapbox p90 raster 7.9-9.0 ms on S24+.
- T-004 | M0 Malaysia areas and rough shapes | DONE | ceo | 2026-11-30. 179 tests. Areas clipped to NE 50m land, gaps filled, missed islands kept (extras). MYS 159 districts, BRN 297 rough cells. Load under 120 ms.
- T-018 | M1 legacy area IDs (auto legacy_ids) | DONE | ceo | 2026-11-30. 200 Dart tests, node 24. Matcher untuned on real upstream data; fetch_adm2.mjs not run end to end.
- T-005 | M0 3D terrain route | BLOCKED | ceo | ui, high. Mapbox (D17: 3D stays on Mapbox). Device test round 1 FAILED (theme switch, start camera, repaint, black map end); builder fixed (197 tests). Round 2 waits for an unlocked phone (ES1).
- T-006 | M0 Timeline parsers | DONE | ceo | 2026-11-29. 52 tests. iOS shape is a guess. Android shape not checked on a real export.
- T-007 | M0 report: stack go/no-go | BACKLOG | - | 
- T-008 | M1 database schema and access rules | BACKLOG | - | tdd, high
- T-009 | M1 local database and guest mode | BACKLOG | - | tdd
- T-010 | M1 country logging and stats | BACKLOG | - | ui
- T-011 | M1 sign-in and offline sync | BACKLOG | - | tdd, high
- T-012 | M1 private photos | BACKLOG | - | ui, tdd
- T-013 | M1 export and account deletion | BACKLOG | - | ui, tdd
- T-014 | M1 beta APK release | BACKLOG | - | 
- T-017 | M0 MapLibre custom style (second provider) | DONE | ceo | 2026-11-30. 147 tests. Flat map = MapLibre with own style (D17). Raster p90 4.6 ms on S24+.
- T-016 | M0 own-drawn map spike (hybrid) | CANCELLED | ceo | 2026-11-29. Developer dropped it (not accurate, too costly). Code deleted. ui, high. Rollback: git tag checkpoint-mapbox-m0.
- T-015 | Theme switch, glass-shatter transition | DONE | ceo | 2026-11-29. 32 tests. Raster p90 4 ms on S24+. Concept changed 3 times.

## RESUME HERE (paused by the developer, 2026-12-01)
All agents are stopped. No flutter, gradle or adb process runs. Done and approved: T-001, T-002, T-003, T-004, T-006, T-015, T-017, T-018. Cancelled: T-016.
Git: tags `checkpoint-mapbox-m0` and `checkpoint-t017-built` exist. Everything after (T-004 B and C, T-005 work, T-017 final, T-018, the 3 DONE renames) is NOT committed (66 files). Ask the developer if a third checkpoint commit is wanted.
1. T-005 (3D terrain route, Mapbox): status BLOCKED. Built (197 tests), UI and logic done. Device round 1 FAILED on 4 points (theme switch, start camera, repaint, black map at replay end); the Builder fixed them (hillshade added, replay zoom capped, `triggerRepaint`, serial style setup; causes of the theme bug and the black map are NOT proven). Round 2 device re-test did not start: the phone was locked, then not connected. To resume: developer connects the S24+ (USB debugging, unlocked, stay awake, plugged in); then SendMessage the tester (ac2484c9bcaf6b19e or a new tester) with the 8-step re-test in the ticket's history (theme switch x3 and during replay; start camera fit; terrain/exaggeration/pitch update without touch; hillshade relief at Kinabalu and Fuji dark and light; replay A and B plus 30 s: black map?; frame times + RAM + idle battery; light style on both routes). Also minor Designer fix: Replay stays enabled when there is no map (no-token build). Then reviewer, DEV_CHECKIN. Pass line: raster p90 about the Mapbox globe (7.9-9.0 ms); round 1 UI-thread p90 was 14-15 ms.
2. Developer must read the Mapbox account usage page after the 3D test: do terrain tile requests show up? (free tier 100 MAU, D16).
3. Then T-007 (M0 go/no-go report: stack choice, Mapbox cap, MapLibre flat, own-drawn dropped, Timeline iOS shape is a guess, Android Timeline not checked on a real export), then M1 tickets T-008..T-014 (all depend on T-007).
4. Open decisions: Mapbox globe fill 110m vs 50m; Kosovo/CYN/SOL/IOA/ATC codes before real user data; shared marks across providers (D17, M1); production map needs a pattern or icon cue (hatch tokens exist); D14 items; legal check before public release (licences CC BY 3.0 geoBoundaries, CC BY 4.0 GeoNames, Natural Earth public domain).
5. Deferred Recommendations list holds the T-002, T-015 polish items.
Phone: if adb shows no device or the screen is locked, ask the developer; never try to unlock. Never print env.local.json (Mapbox pk. token). Tickets: edit only with the Edit tool.

## External steps (developer does)
<!-- ES1 | what | needed by tickets | todo/done -->
- ES1 | Start Android emulator or connect phone with USB debugging (for screenshots) | UI tickets | todo
- ES2 | Mapbox public token (pk.) saved in env.local.json (git-ignored). Mapbox account done, no card asked. | T-003 | done (pk. token present)
- ES3 | Mapbox secret token (sk., DOWNLOADS:READ) in C:\Users\User\.gradle\gradle.properties, only if the build gives 401 | T-003 | todo (maybe)

## Open Questions / Risks
- Accounts the developer must create (free): Supabase, Mapbox (check card rule), Google Cloud (Google sign-in). The CEO never creates accounts.
- Free tier limits may break sync or storage. See D8.

## Deferred Recommendations
- T-004 Part A (decide at Part B check-in): auto-fill `legacy_ids` in fetch_adm2.mjs (about 40 lines + 1 test). Minor: stream size cap in common.mjs, fetchDate in BRN sites asset, missing BRN_vor sha, doubled .gitignore block, add "simplified" to MYS credit, test JS fnv1a equals Dart areaId, S24+ load time.
- T-015: lite mode never turns on by itself (no weak-phone test). Old overlay snaps away on a tap during a run. Capture frame has a 28-31 ms build spike (hidden by overlay). System dark-mode toggle while app runs not tested.
- T-002: align helper text, error text and text buttons flush left (now 16 dp indent). Spinner faint in light mode. No tests for focus ring, hover, reduce-motion, fullWidth button.

## Changelog (latest 10 only)
- 2026-11-30: T-018 DONE. Automatic old-to-new area ID map (`legacy_ids`) when area data updates (CITY-08). T-005 device re-test waits for an unlocked phone.
- 2026-11-30: T-004 DONE. Areas on the flat MapLibre map; edges equal the NE 50m shape; missed islands kept as land-coloured extras (developer rule). T-018 (legacy IDs) created.
- 2026-11-30: T-017 DONE. Flat map = MapLibre with own style (offline, no cap). Globe = Mapbox (D17).
- 2026-11-29: T-003 DONE. Mapbox picked for beta (D16). Own-drawn map spike T-016 started. Checkpoint tag `checkpoint-mapbox-m0`.
- 2026-11-29: T-006 DONE. Timeline parsers (Android, iOS guess) in lib/timeline/. Old Takeout formats unsupported.
- 2026-11-29: T-015 DONE. Theme switch with glass-shatter transition (symbiote tar dropped).
- 2026-11-29: T-001 DONE. Flutter, Android SDK, git installed. App runs on S24+.
- 2026-11-29: T-002 DONE. Developer asked for symbiote theme transition: T-015 created.
- 2026-11-29: Grilling done. Roadmap approved. Tickets T-001..T-014 created.









