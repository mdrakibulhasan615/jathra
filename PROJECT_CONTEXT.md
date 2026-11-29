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
- D16: Map provider = Mapbox only (globe works, no card, 100 MAU hard cap: 12 testers fit). Developer dropped MapLibre (2026-11-29: its free demo basemap is multi-colour) and the own-drawn map (T-016: not accurate, too costly). Custom look: use a Mapbox Studio style or an empty style plus our own layers. Before public launch: add a card or re-decide. Keep the map interface thin.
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
- T-004 | M0 Malaysia areas and rough shapes | BLOCKED | ceo | ui, tdd, high. Part A done (tested, review PASS, 92 tests). Part B waits for T-003 (ES2).
- T-005 | M0 3D terrain route | BACKLOG | - | ui, high
- T-006 | M0 Timeline parsers | DONE | ceo | 2026-11-29. 52 tests. iOS shape is a guess. Android shape not checked on a real export.
- T-007 | M0 report: stack go/no-go | BACKLOG | - | 
- T-008 | M1 database schema and access rules | BACKLOG | - | tdd, high
- T-009 | M1 local database and guest mode | BACKLOG | - | tdd
- T-010 | M1 country logging and stats | BACKLOG | - | ui
- T-011 | M1 sign-in and offline sync | BACKLOG | - | tdd, high
- T-012 | M1 private photos | BACKLOG | - | ui, tdd
- T-013 | M1 export and account deletion | BACKLOG | - | ui, tdd
- T-014 | M1 beta APK release | BACKLOG | - | 
- T-017 | M0 MapLibre custom style (second provider) | TESTING | tester | ui. Built (146 tests, APK builds). Device test on S24+ running.
- T-016 | M0 own-drawn map spike (hybrid) | CANCELLED | ceo | 2026-11-29. Developer dropped it (not accurate, too costly). Code deleted. ui, high. Rollback: git tag checkpoint-mapbox-m0.
- T-015 | Theme switch, glass-shatter transition | DONE | ceo | 2026-11-29. 32 tests. Raster p90 4 ms on S24+. Concept changed 3 times.

## RESUME HERE (paused by the developer, 2026-11-29)
All agents are stopped. The `flutter run` process is stopped. Nothing is running. Nothing since the first checkpoint is committed (tag `checkpoint-mapbox-m0`, commit dddf72d).
1. T-017 (MapLibre custom style): status TESTING. Built, 146 tests, analyze clean, debug APK builds. The device test on the S24+ did NOT finish (stopped). To resume: developer reconnects the phone (USB debugging, unlocked, stay awake). CEO sends the tester the device test for T-017 (style look light and dark, accuracy zoomed in, tap cycle, 50m parse time, frame times vs Mapbox 7.9-9.0 ms, airplane mode). Then reviewer, then DEV_CHECKIN.
2. After T-017: ask the developer if Mapbox fill should switch from 110m to 50m (Mapbox draws coarse fill over an accurate basemap).
3. T-004 Part B (draw and colour Malaysia districts on Mapbox) is free to start (T-003 is DONE). Part A is done. Deferred items for T-004 are in "Deferred Recommendations".
4. Then T-005 (3D terrain route), T-007 (go/no-go report), then M1 tickets T-008..T-014. Note: Mapbox free tier is 100 monthly active users (D16).
5. Open decisions: Kosovo/CYN/SOL codes (before M1), MapLibre error text for layer failures, D14 items, legal check before public release.
6. Cancelled: T-016 (own-drawn map). MapLibre demo style removed; MapLibre now returns only with our own style (T-017).
Phone: if adb shows no device, ask the developer. Never print env.local.json (Mapbox pk. token).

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
- 2026-11-29: T-003 DONE. Mapbox picked for beta (D16). Own-drawn map spike T-016 started. Checkpoint tag `checkpoint-mapbox-m0`.
- 2026-11-29: T-006 DONE. Timeline parsers (Android, iOS guess) in lib/timeline/. Old Takeout formats unsupported.
- 2026-11-29: T-015 DONE. Theme switch with glass-shatter transition (symbiote tar dropped).
- 2026-11-29: T-001 DONE. Flutter, Android SDK, git installed. App runs on S24+.
- 2026-11-29: T-002 DONE. Developer asked for symbiote theme transition: T-015 created.
- 2026-11-29: Grilling done. Roadmap approved. Tickets T-001..T-014 created.









