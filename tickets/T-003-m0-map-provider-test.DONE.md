---
id: T-003
title: m0-map-provider-test
status: DONE
milestone: MVP
complexity: high
tdd: false
ui: true
designer_codes: true
depends_on: [T-002]
completed: 2026-11-29
fix_loops: 1
---

# T-003 m0-map-provider-test
✅ DONE 2026-11-29

## Goal
Test Mapbox against MapLibre. Show a globe and a flat world map. Colour countries by status (Natural Earth). Pick one provider. Check card rule and free-tier limits.
Spec: PLAN_OVERVIEW.md. Context: PROJECT_CONTEXT.md.

## Acceptance criteria
- [x] Both providers tried, or Mapbox rejected with reason.
- [x] Countries colour on tap on the Android phone.
- [x] Written choice with reason in the ticket.

## Plan (Planner)
Checked on pub.dev 2026-11-29. Uncertain: current docs show no secret download token. Try the build without it. If Gradle gives 401, the developer makes an `sk.` token with DOWNLOADS:READ and puts it in `C:\Users\User\.gradle\gradle.properties` as `MAPBOX_DOWNLOADS_TOKEN`.
- Packages: `mapbox_maps_flutter ^3.36.0`; fallback `maplibre ^0.4.0` (globe on Android is a risk: test it).
- Files in `lib/m0/`: map_test_page.dart (switch Mapbox/MapLibre, Globe/Flat, theme), status_colors.dart (T-002 tokens, no new colours), frame_probe.dart. Natural Earth 110m GeoJSON in `assets/m0/` with ISO_A3. Do not change the production home.
- Colour: ONE GeoJSON source, ONE fill layer, data-driven `match` on iso3. Tap = query rendered features. Cycle unmarked, been, lived, wishlist. Multi-polygon countries colour whole.
- Tokens: public `pk.` via `--dart-define-from-file=env.local.json` (git-ignored, also `*.local.*`). Never print tokens.
- Frame timing: profile build on S24+, `addTimingsCallback`, last 600 frames, p50/p90/p99, count over 16.7 and 8.3 ms. Scenarios (10 s each, both providers): globe idle, globe drag, flat pinch, 10 taps. Native map cost may be missed: judge by feel and `dumpsys gfxinfo`.
- Pass line (proposed): p90 raster <= 8 ms, no visible stutter on globe drag.
- Decision rule (CEO): Mapbox wins if it works and needs no card. MapLibre wins if Mapbox fails, asks for a card, or free tier is too small for 12 beta testers.
- Edge: missing token (clear message), no network, ocean tap, Malaysia/Indonesia multi-polygon, antimeridian (Russia, Fiji), light and dark theme.
- Record: card rule and free-tier limits with source link and date.
- Not checked: Gradle behaviour, current free-tier numbers, MapLibre globe on Android.
## Design fixes (Designer, after test round 2)
- `map_test_page.dart`: provider/Globe/Flat/Theme row pinned at top of the panel; hint, chips and stats scroll below; panel capped at 50% height; map keeps height. `design_demo_screen.dart`: button shows when `!kReleaseMode`. New widget test at 360x640, 1.3 text scale. 131 tests pass, analyze clean. Not checked on a device.

## Design (Designer, wrote UI code)
- Files: `lib/m0/status_colors.dart` (Status enum, statusColor), `map_probe.dart` (MapProbe: setProjection, setStatus, onCountryTap, build, plus `error` ValueListenable and dispose), `m0_probes.dart` (MapProviderKind, empty `m0Probes` map: Builder adds one factory per provider), `frame_stats.dart` (p50/p90/p99, counts over 16.7 and 8.3 ms), `map_test_page.dart` (`MapTestPage(probes:)`), `test/m0/m0_test.dart`. Edited `lib/design/demo/design_demo_screen.dart`: debug-only "Open map test (M0)" button.
- Page collects raster times itself (last 600 frames), so no `frame_probe.dart`. Theme toggle uses `ShatterTransition.switchTo`. Error banner above the map. No new tokens.
- 102 tests pass, analyze clean. Not checked: real phone layout, 360 dp text-scale overflow, Globe/Flat 48 dp targets with real maps. No screenshot yet.
## Build notes (Builder)
- Packages: `mapbox_maps_flutter 3.36.0` (native SDK 11.36.0), `maplibre 0.4.0`. No Gradle 401, so ES3 (sk. token) is not needed. No change in `android/`.
- Warning: Gradle installed Android SDK package CMake 3.22.1 by itself during the build (Google SDK download, not asked).
- Files: `lib/m0/country_layer.dart` (iso3Of, prepareCountries, loadCountries, hexOf, fillColorExpression), `mapbox_probe.dart`, `maplibre_probe.dart`, `m0_probes.dart` (both registered). Asset `assets/m0/ne_110m_admin_0_countries.geojson` 838,726 bytes, 177 features, sha256 6866c877...977f. iso3 fix: NOR, FRA, KOS, CYN, SOL (KOS/CYN/SOL are not ISO codes; Kosovo is often XKX; decide before M1).
- One GeoJSON source + one fill layer (opacity 0.6) per provider. Tap: layer tap (Mapbox `TapInteraction`, MapLibre `FillStyleLayer.onClick`); ocean tap sends nothing.
- MapLibre: demo style `https://demotiles.maplibre.org/style.json`, no dark version (only fills change with theme). No globe on Android (docs: web only), so flat only with a banner note. Mapbox: light-v11 and dark-v11; theme change reloads style and layer.
- Token is never logged. Mapbox error text strips `access_token=`.
- 111 tests pass, analyze clean, debug APK builds (642 s). Not checked (needs phone): real render, tap colour, Mapbox globe, style reload on theme change, no network, missing token run, frame timing, antimeridian and multi-polygon look, 0.8 MB GeoJSON over the channel speed, card and free-tier rules.

- Review fixes (Builder, fix loop 1): Mapbox style reload moved out of build() into `_onThemeChanged()` (also called in `_onMapCreated`); `_onStyleLoaded` removes existing layer and source before adding. MapLibre shows fixed text "No network. Map tiles did not load." (raw error only to debugPrint). `_error` disposed in both probes. 138 tests pass, analyze clean. Not tested: Mapbox theme-change logic (needs a device).

## Choice (CEO, from developer's Mapbox Account usage page, 2026-11-29; screenshot from the developer, not a link)
- Card rule: the developer did not have to enter a card. No card on the account.
- Free limits shown without a card: Maps SDKs for Mobile 100 monthly active users; Map Loads for Web 5k; Static Tiles API 20k tile requests; Static Images API 5k requests. These are hard limits: the developer says the app cannot go over them for now.
- Pick: MAPBOX for the M0/M1 beta. Reasons: globe works on Android (MapLibre has no globe there); better tap and style handling; 100 monthly active users covers the 12-tester beta (D6). MapLibre stays the fallback (flat only, free demo tiles).
- Risk: the 100 MAU cap is a hard ceiling for a public release with no card. Developer and test phones count as users. Before public launch: add a card (budget decision), or switch to MapLibre with self-hosted or free tiles. Keep the `MapProbe` interface so the switch is small. Add to D14.

## Test report (Tester)
Round 3 PASS (after review fixes; S24+, profile build, 138 tests, analyze clean, no token in shots or logs). Shots in `.shots/t3r_*.png`.
- Pinned top row (Mapbox, MapLibre, Globe, Flat, Theme) is not cut, light and dark, at 1x and font scale 1.3 (row wraps to 3 lines and fits). Only the lower panel scrolls. Debug button shows in profile build.
- Mapbox theme change: 4 fast toggles, then 1, then 3: no "source exists" banner; basemap changes; country colours (Sudan lived, Nigeria been) stay.
- MapLibre no network: fixed text "No network. Map tiles did not load." No Java text, no crash. Mapbox banner shows its own text ("Mapbox error (STYLE): Failed to load style ... Online connectivity is disabled.").
- Frame timing unchanged: page p90 raster 8.8 to 8.9 ms on the globe (8 ms line missed by a small amount, no visible stutter).
- Phone restored (airplane off, font scale 1.0; app data cleared). Not tested: pinch zoom, MapLibre dark theme (no dark style).

Round 2 PASS with notes (S24+, profile build, 111 tests, analyze clean, no token in logs). Evidence: `.shots/t3_*.png`, `t3_gfx_*.txt`, `t3_mem_*.txt`.
- Mapbox: globe and flat render, light and dark. Tap cycle works (Russia: been, lived, wishlist, unmarked). Ocean tap sends nothing. Malaysia (peninsula + Borneo), Indonesia, Russia, Fiji colour whole. Theme switch reloads style, colours keep. Colours look pale: 0.6 opacity blends with grey basemap.
- MapLibre: flat only (banner for globe). Demo basemap is multi-colour, so status colours have low contrast. No dark style.
- Frame timing, page p90 raster ms (gfxinfo p90): Mapbox globe idle 9.0 (11), globe drag 7.9 (13), flat pan 8.1 (11), 10 taps 9.0 (13). MapLibre taps 6.1, drag 5.8 (gfxinfo 0 frames). No visible stutter. Pass line 8 ms missed by about 1 ms in idle and taps (numbers include load frames).
- RAM (PSS): Mapbox 740 MB (graphics 420), MapLibre 709 MB (graphics 388).
- No network: both show a clear banner, no crash, if no cache. MapLibre banner shows raw "UnknownHostException". With cache both still draw. No token: banner "Mapbox token missing...", no crash.
- MYS area decode on phone (T-004 Part A): 41 ms first run, 7-15 ms later (159 areas, 199,181 bytes). Budget 500 ms: PASS.
- Minor: profile build hides the debug button (`kDebugMode`); tester used a temporary entry file (deleted). The page panel scrolls under the map and cuts the top button row (Designer).
- Not tested: flat pinch zoom (adb is one finger), Fiji antimeridian copy, Russia east edge, MapLibre dark theme. Not checked: Mapbox card rule and free-tier limits (developer reads Billing page).

Round 1 BLOCKED: phone has a PIN/pattern lock, screenshots black. Only `flutter test` (111 pass), analyze (clean), and profile install+start passed. Steps for render, tap colour, frame timing, failure cases, MYS decode time not run. Developer must unlock and keep the phone awake.
## Review verdict (Reviewer)
Round 2: VERDICT: PASS. BLOCKING: none. CEO_RECOMMENDATION: none.
Both round 1 blocking items met (Choice section with card rule, limits, pick, reason, risk; new shots show the pinned row in full). Non-blocking fixes are in the code and tested. No token in tracked files (only the pattern text at the Review verdict line). Token is in the ignored `build/` and `.dart_tool/` binaries, as expected for dart-define.
Non-blocking for M1: `maplibre_probe.dart:91` shows "No network" for every map error (including layer-add failures); fix the text. Decide Kosovo/CYN/SOL codes.
Not checked: scan for an `sk.` token in build binaries (permission denied); Mapbox theme reload on a device by the reviewer (accepted tester round 3); the free-tier numbers (from the developer's screenshot).

Round 1: VERDICT: NEEDS_FIXES (fix_loops 1).
BLOCKING: (1) No written provider choice with reason; needs Mapbox card rule and free-tier limits from the developer (Billing page) with source link and date. Owner: developer + CEO. (2) Device shots are older than the Designer fix; take new shots of the pinned top row in light and dark, at 1x and large text scale. Owner: Tester.
Non-blocking (fix before M1): `mapbox_probe.dart:55-58` style reload runs inside build(); a theme change before onMapCreated keeps the old basemap; a change during `_onStyleLoaded` can call addSource twice ("source exists" banner). `maplibre_probe.dart:63` shows raw exception text. `_error` is never disposed in either probe. Ticket had "## Build notes" twice. Decide Kosovo/CYN/SOL codes before M1.
Passed: no `pk.eyJ`/`sk.eyJ` in repo, `env.local.json` ignored and untracked, token only via `String.fromEnvironment`, error text redacted; colour expression and iso3 mapping correct and tested; text cue plus icons (colour not alone); p90 about 1 ms over 8 ms line accepted for M0.
Not checked: APK and build folder for an embedded token (a dart-define token is in the APK by design: keep it a public pk. token with URL restrictions).

## Developer sign-off
- [x] Approved on: 2026-11-29

