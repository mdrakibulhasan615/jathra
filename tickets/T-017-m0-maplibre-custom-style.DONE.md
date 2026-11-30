---
id: T-017
title: m0-maplibre-custom-style
status: DONE
milestone: MVP
complexity: normal
tdd: false
ui: true
designer_codes: true
depends_on: [T-003]
completed: 2026-11-30
fix_loops: 0
---

# T-017 m0-maplibre-custom-style
✅ DONE 2026-11-30

## Goal
Developer request (2026-11-29): "if you can use a custom MapLibre map then use it too".
Bring MapLibre back as a second map provider, but with our OWN style (colours from the T-002 tokens, no multi-colour demo basemap). MapLibre has no monthly user cap, so it can carry users past the Mapbox 100 MAU limit (D16). Mapbox stays the main provider with the globe. MapLibre is flat only on Android (maplibre 0.4.0 docs).
Earlier code for the MapLibre probe is in git tag `checkpoint-mapbox-m0` (`lib/m0/maplibre_probe.dart`).

## Acceptance criteria
- [x] MapLibre shows a flat world map in our own colours, light and dark (no demo style).
- [x] Country fill by status, tap cycle, same `MapProbe` interface as Mapbox.
- [x] Style source is free, needs no card, and needs no account (or the developer creates one). Terms and limits are written in the ticket with a link and a date.
- [x] Coast and border accuracy is checked against what the developer wants ("accurate" map). The result is written down.
- [x] Frame times on the S24+ with the same scenarios as T-003 (flat pan, 10 taps).

## Research (agent, read 2026-11-29)
Warning: no free tile source is a guaranteed service.
- OpenFreeMap (openfreemap.org, /tos/): MIT, no key, no account, no card, no cap on public instance, OSM-based (fine coast and borders; zoom 0-5 generalised). Terms may end without notice. Needs network. Offline download max 3,000 tiles / 50 MB. Commercial use not addressed by terms. OSM/OpenMapTiles credit needed.
- Protomaps (docs.protomaps.com/basemaps/downloads): daily planet PMTiles (about 120 GB, zoom 0-15; cut with `pmtiles extract --maxzoom`), ODbL, you host the file. Android PMTiles support in `maplibre` 0.4.0: not found (changelog says web only).
- Natural Earth (naturalearthdata.com/about/terms-of-use/): public domain, commercial use allowed, no credit needed, no account. GeoJSON as an app asset = fully offline, no server, no cap. Scales 1:10m, 1:50m, 1:110m. Borders are generalised; some are disputed.
- Style: write style JSON by hand (asset) or edit in Maputnik (free web). Minimal layers: background (water), fill (land), line (borders). Mapbox Studio export skipped (needs account).
- `maplibre` 0.4.0 API (pub.dev docs): `MapStyle.asset/json/url/file`; `StyleController.of(context)` with `.sources.add / updateGeoJsonData / remove` and `.layers.add / move / remove`. 0.4.0 is breaking (old addLayer/addSource gone). Exact GeoJSON source and fill layer class names, and asset paths in a source `data` field: not confirmed.
- Globe on Android: only in MapLibre Native pre-releases (android-v2026.11.2-globe); stable android-v13.8.0 does not mention it. We need flat only.
- Recommendation: bundle Natural Earth 1:50m GeoJSON (countries plus land) as assets, write a small style JSON (water, land, borders), load with `MapStyle.asset`, add status fill on top. No server, no key, no cap, offline. Use 1:110m if slow; 1:10m only for detail.
- Risks: disputed borders; a few MB GeoJSON may parse slowly on weak phones; iso code mismatches; `maplibre_native_ffi` is new in 0.4.0 (expect bugs).
- Link: https://github.com/maplibre/maplibre-native/releases (globe notes).

## Plan (CEO, from the research; planner skipped)
- Data: one download approved by the developer: `ne_50m_admin_0_countries.geojson` (about 5 MB, public domain) from github.com/nvkelso/natural-earth-vector, saved in `assets/m0/` with sha256 and source noted in `assets/m0/SOURCES.md`. Land comes from the same file (union of countries, no second download).
- Style: own style JSON in `assets/m0/maplibre_style_light.json` and `_dark.json` (version 8; layers: background = water, fill = land, line = borders; colours from T-002 tokens, no new colours). Loaded with `MapStyle.asset`. No network, no key, no attribution duty (optional credit line in the info text).
- Provider: restore `lib/m0/maplibre_probe.dart` from tag `checkpoint-mapbox-m0` and adapt it. Restore the `maplibre ^0.4.0` dependency and the Mapbox/MapLibre switch on the test page. MapLibre is flat only (banner text: "Globe: Mapbox only").
- Status fill on top: `sources.add` GeoJSON + `layers.add` fill layer (names to confirm on a device first), same `fillColorExpression` and iso3 as Mapbox. Tap cycle as Mapbox.
- Mapbox keeps its 110m fill until the developer decides to switch it to 50m (one-line change if the loader takes the asset path).
- Check on a device: asset style loads, parse time of 50m GeoJSON on the S24+, frame times (flat pan, 10 taps), light and dark.
- Split (designer_codes true): Designer writes the two style JSON files and restores the provider switch on the page. Builder adds dependency, 50m asset, probe, wiring, tests.
- Risks: new `maplibre_native_ffi` backend; asset path in a source `data` not confirmed (fall back: load GeoJSON string in Dart and use the source API); disputed borders in Natural Earth.

## Plan (Planner)
## Design (Designer, wrote UI code)
- Files: `assets/m0/maplibre_style_light.json`, `maplibre_style_dark.json`, `maplibre_style_README.md`. Layers `water` (background), `land` (fill), `borders` (line). GeoJSON source `land` has `"data": "REPLACE_BY_CODE"` (Builder injects data and declares assets in pubspec).
- Colours (T-002 tokens): light water = `outline`, land = `surface`; dark water = `background`, land = `surface`; borders `outlineStrong` at 0.5 (light) / 0.35 (dark). Contrast against the 0.6 status fill not measured.
- `lib/m0/map_test_page.dart`: provider switch back (shown only when more than one probe factory exists); with MapLibre selected the Globe button is disabled ("Globe: Mapbox only") and Flat shows selected. Pinned row and 50% cap kept. Also added `maplibre` to the `MapProviderKind` enum in `lib/m0/m0_probes.dart` (outside the allowed list; needed to compile).
- New widget test with two fake probes. 137 tests pass, analyze clean. No phone build, no screenshot.

## Design (Designer)
## Design fix (Designer, after test round 1)
- Dark land is now token `outline` #2A313B (was `surface`): land vs water 1.44:1 (was 1.10). Dark border opacity 0.5 (was 0.35). Dark status colours on land at 0.6: Been 3.03, Lived 3.16, Wishlist 3.03 (all pass 3:1).
- Light: land vs water 1.41:1. Status colours on white at 0.6: Been 2.54, Lived 2.56, Wishlist 2.37 (fail 3:1); no token swap helps (white is the lightest land). Ratios and note in `assets/m0/maplibre_style_README.md`.
- CEO code change (small): `mapLibreOpacity(Brightness)` in `lib/m0/country_layer.dart` gives 0.8 on light and 0.6 on dark; `fillOpacityExpression` takes an opacity argument; used in `maplibre_probe.dart` (both places). New test. 147 tests pass, analyze clean. Mapbox stays at 0.6. Not yet seen on a device.

## Build notes (Builder)
- Download (approved): `assets/m0/ne_50m_admin_0_countries.geojson` 3,083,490 bytes, 242 features, from raw.githubusercontent.com/nvkelso/natural-earth-vector (HTTP 200, no redirect), sha256 `3e458fc0...b7fdeb`, recorded in `assets/m0/SOURCES.md`.
- `pubspec.yaml`: `maplibre ^0.4.0` back (maplibre 0.4.0, maplibre_native 0.4.0, maplibre_native_ffi 0.202611.0; mapbox_maps_flutter 3.36.0) + the 50m asset and two style assets.
- `lib/m0/maplibre_probe.dart` restored and adapted: style by theme; fixed error text; `_error` and `_style` disposed; a globe request keeps the map flat with a note. `lib/m0/country_layer.dart`: `countries50mAsset`, `loadCountries([asset])` with one cache per asset (Mapbox still uses 110m). Factory registered in `m0_probes.dart`.
- API used: `ml.MapStyle.json(injectLand(styleAsset, preparedGeoJson))` (GeoJSON string in the `land` source); status fill `ml.FillStyleLayer(sourceId: 'land', color: ml.Expression<Color>.raw(fillColorExpression(...)), opacity: ml.Expression.literal(0.6), onClick: ...)` added with `StyleController.layers.add`; theme change gives a new `MapStyle` loaded in `didUpdateWidget`.
- Deviations: no second GeoJSON source (the fill layer uses the style's `land` source, 50m data in memory once). iso3 order is ISO_A3, then ADM0_A3 (ISO_A3_EH removed: it gave AUS to Indian Ocean Ter. and Ashmore and Cartier Is.; those two now get IOA and ATC, not ISO codes; 110m codes unchanged).
- 145 tests pass, analyze clean, debug APK builds (64 s). Nothing checked on a phone.
- CEO follow-up done (checked by CEO in code, gate re-run: analyze clean, 146 tests): unmarked countries are transparent on MapLibre (`fillOpacityExpression`, opacity 0 but still tappable); error text is "Map failed to load." The Builder's own report on this follow-up was not delivered.
- Not verified without a phone: style loads and looks right light and dark; 50m parse time on the S24+; tap gives iso3, ocean tap nothing; theme change puts the fill back; frame times.

## Test report (Tester)
Round 2 PASS (re-check after the contrast fix; S24+, profile build, 147 tests, analyze clean, phone settings unchanged, no process left). Shots `.shots/t17b_*.png`.
- Dark: land clearly lighter than water; borders fine; small islands read as filled shapes. Been (blue, Malaysia), Lived (green, Indonesia), Wishlist (amber, Thailand) readable; Been weakest but fine.
- Light (0.8 opacity): the three colours strong and clear; borders fine; Wishlist on Eritrea readable. World view readable in both themes.
- Theme toggle: mark in dark, toggle to light (0.8), tap Cambodia, toggle back (0.6): no stale opacity, no lost marks.
- Frame times, dark, flat pan 10 s: raster p50 3.6, p90 4.6, p99 5.8 ms, 0 jank; taps p90 5.7-7.0 ms. Not slower than round 1.
- Not tested: Mapbox page, zoom above 5, Italy and Norway zoom, lower-end phone; pinch (double taps used).
Round 1 PASS with notes (S24+, profile build; 146 tests, analyze clean; phone settings restored, flutter run stopped). Shots `.shots/t17_*.png`. CEO looked at `t17_ml_dark_borneo.png` and `t17_toggle_pair.png`.
- Own style PASS: token colours in light and dark, no demo colours; Globe disabled with "Globe: Mapbox only"; unmarked transparent (our land colour shows).
- Tap cycle PASS on RUS, MYS, IDN, FJI, FRA, NOR (also KAZ, SWE, LBY, EGY); ocean tap changes nothing; theme toggle returns the fill and flips the style.
- Load: map drawn about 1.2 s after the MapLibre tap on a cold start (first 50m parse), measured with screencap every 0.46 s (+-0.4 s).
- Airplane mode PASS: cold start with the radio off draws the full map.
- Frame times (MapLibre, dark): flat pan p50 3.5, p90 4.6, p99 5.4 ms, 0 jank; 10 taps p50 4.0, p90 6.7, p99 8.3 ms. Mapbox p90 was 7.9-9.0, old demo style 5.8-6.1. gfxinfo shows 0 frames (not usable). PSS 713 MB after taps (Mapbox loaded earlier in the same process).
- Quality: light clean (white land, grey-blue water). Dark: land (#1a1d24) barely lighter than water; the map reads mainly through border lines; small islands are thin outlines only. 50m is fine at world and country zoom (Borneo, Sumatra, Italy decent; Norway main fjords, outer skerries missing); 10m needed for fine detail. Fiji is a dot at world zoom. France fill includes overseas parts (expected for iso3). No labels, quieter than Mapbox.
- Status colours readable on our land (dark Been is weakest but fine; light Lived and Wishlist slightly muted).
- Not MapLibre: Mapbox page showed "Mapbox error (TILE): ... ERR_NAME_NOT_RESOLVED" with the radio on (first Mapbox flat view and again later); may be a DNS issue on this network; check if it repeats. Statuses reset when switching providers (design).
- Not tested: Italy and Norway zoom in dark; Malaysia/Borneo zoom in light; zoom above 5; Wishlist on light land on small countries. No lower-end phone.
## Review verdict (Reviewer)
VERDICT: PASS. BLOCKING: none. fix_loops 0.
CEO_RECOMMENDATION (done by the CEO, no loop): README said 0.6 and "light under 3:1"; fixed. Light ratios at 0.8 computed: Been 3.62, Lived 3.68, Wishlist 3.29 (pass 3:1). The earlier line "Contrast ... not measured" is superseded by the Design fix section.
Evidence: gate re-run (analyze clean, 147 tests); sha256 of the 50m file matches SOURCES.md; public domain, one host; no tracked `pk.eyJ`/`sk.eyJ`; lifecycle ok (one style per theme in a cache, layer re-added in `onStyleLoaded`, `_taps`, `_error`, `_style` disposed); expressions sorted and unique, unmarked opacity 0 but tappable; iso3 tests cover ISO_A3_EH removal and KOS, CYN, SOL, IOA, ATC.
Notes: (1) before real user data, map KOS, CYN, SOL, IOA, ATC to the app's country list (for example SOL to SOM). (2) Small race: an old style's `layers.add` can finish after a theme change; not seen on the device; harmless for M0. (3) On the map colour is the only cue; text cue is "Last tap" and the legend chips with icons. Fine for M0; the production map needs a pattern or icon cue (hatch and dots tokens exist). (4) The developer's own judgement on accuracy is needed at DEV_CHECKIN.
Not checked: Mapbox regressions, a lower-end phone.
<!-- VERDICT: PASS | NEEDS_FIXES -->
<!-- BLOCKING: ... -->
<!-- CEO_RECOMMENDATION (optional): ... -->

## Developer sign-off
- [x] Approved on: 2026-11-30
