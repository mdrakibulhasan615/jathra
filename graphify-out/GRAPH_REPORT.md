# Graph Report - Been  (2026-11-30)

## Corpus Check
- 153 files · ~74,421 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 20 file(s) not represented in the graph (top: .xml 7, (none) 3, .ttf 3)

## Summary
- 1684 nodes · 2132 edges · 117 communities (93 shown, 24 thin omitted)
- Extraction: 99% EXTRACTED · 1% INFERRED · 0% AMBIGUOUS · INFERRED: 16 edges (avg confidence: 0.93)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `a86742a3`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- shatter_transition.dart
- design_demo_screen.dart
- geo_parse.dart
- colors.dart
- timeline_test.dart
- pubspec.yaml
- PLAN.md: Travel & Summit Tracker (working title)
- status.dart
- models.dart
- map_test_page.dart
- Design (Designer)
- app_text_field.dart
- T-015 theme-switch-glass-shatter
- app_card.dart
- PROJECT_CONTEXT.md
- You are The CEO
- T-001 toolchain-setup
- T-006 m0-timeline-parsers
- app_button.dart
- spacing.dart
- gen_brn_voronoi.dart
- template.sh
- T-005 m0-3d-route
- T-007 m0-report-go-no-go
- T-008 m1-database-and-access-rules
- T-009 m1-local-db-and-guest-mode
- T-010 m1-country-logging
- T-011 m1-sign-in-and-sync
- T-012 m1-private-photos
- T-013 m1-export-and-delete
- T-014 m1-beta-apk-release
- T-000 <title>
- status_chip.dart
- UI craft
- area_clip_test.dart
- theme.dart
- theme_controller.dart
- StatelessWidget
- common.mjs
- format_detector.dart
- analysis_options.yaml
- context7
- MainActivity.kt
- asd-ste100.md
- CustomPainter
- _Scope
- LESSONS.md
- README.md
- natural_edges.dart
- T-004 m0-areas-and-rough-shapes
- mapbox_probe.dart
- geo_types.dart
- maplibre_probe.dart
- clip.dart
- country_layer.dart
- mapbox_route3d.dart
- m0_test.dart
- timeline_importer.dart
- app_pressable.dart
- natural_edges_test.dart
- T-017 m0-maplibre-custom-style
- T-003 m0-map-provider-test
- MapLibre style (T-017)
- voronoi.dart
- typography.dart
- SOURCES.md
- T-016 m0-own-drawn-map-spike
- ios_parser.dart
- area_codec.dart
- map_probe.dart
- Wayfinder
- area_ui_test.dart
- geo_assets_test.dart
- package:summit_tracker/geo/geo.dart
- polygon_math.dart
- package:flutter_test/flutter_test.dart
- geo_types.dart
- theme_switch_test.dart
- area_layer.dart
- gen_timeline_fixture.dart
- app_scaffold.dart
- Map: <effort title>
- route_data.dart
- MapProbe
- setMapError
- route3d_page_test.dart
- area_view_controller.dart
- hatch_tile.dart
- DECISION_TEMPLATE.md
- route3d_page.dart
- package:material_ui/material_ui.dart
- frame_stats.dart
- legacy_report.mjs
- m0_probes.dart
- T-018 m1-legacy-area-ids
- area_credit.dart
- clip_adm2.mjs
- motion.dart
- ref_node_fs
- overlap.mjs
- package.json
- geo_fixtures.dart
- legacy_ids_test.dart
- route3d_entry.dart

## God Nodes (most connected - your core abstractions)
1. `T-004 m0-areas-and-rough-shapes` - 22 edges
2. `main()` - 16 edges
3. `die()` - 16 edges
4. `PLAN.md: Travel & Summit Tracker (working title)` - 16 edges
5. `PROJECT_CONTEXT` - 15 edges
6. `T-018 m1-legacy-area-ids` - 14 edges
7. `ringArea()` - 14 edges
8. `main()` - 13 edges
9. `T-005 m0-3d-route` - 13 edges
10. `T-017 m0-maplibre-custom-style` - 13 edges

## Surprising Connections (you probably didn't know these)
- `Fix round 2 (Builder, checked by the CEO, 2026-11-30)` --references--> `previousFor()`  [INFERRED]
  tickets/T-018-m1-legacy-area-ids.DONE.md → tool/geo/legacy_report.mjs
- `Plan (CEO, 2026-11-30; planner skipped: goal is clear; no phone needed)` --references--> `matchAreas()`  [INFERRED]
  tickets/T-018-m1-legacy-area-ids.DONE.md → tool/geo/legacy_ids.mjs
- `Review verdict (Reviewer)` --references--> `previousFor()`  [INFERRED]
  tickets/T-018-m1-legacy-area-ids.DONE.md → tool/geo/legacy_report.mjs
- `Fix round (Builder, checked by the CEO, 2026-11-30)` --references--> `buildLegacy()`  [INFERRED]
  tickets/T-018-m1-legacy-area-ids.DONE.md → tool/geo/legacy_report.mjs
- `Test report (Tester, 2026-11-30, no phone)` --references--> `recordSource()`  [INFERRED]
  tickets/T-018-m1-legacy-area-ids.DONE.md → tool/geo/common.mjs

## Import Cycles
- None detected.

## Communities (117 total, 24 thin omitted)

### Community 0 - "shatter_transition.dart"
Cohesion: 0.02
Nodes (71): a, abs, _base, box, build, buildShards, _c, capture (+63 more)

### Community 1 - "design_demo_screen.dart"
Cohesion: 0.06
Nodes (28): AppPressable, _AppPressableState, ShatterTransition, ShatterTransitionState, build, createState, _gap, _go (+20 more)

### Community 2 - "geo_parse.dart"
Cohesion: 0.12
Nodes (16): activities, _degrees, _fromMs, _geoUri, lat, LatLng, lng, m (+8 more)

### Community 3 - "colors.dart"
Cohesion: 0.10
Nodes (19): AppColors, background, brightness, contrastRatio, dark, error, focusRing, forBrightness (+11 more)

### Community 4 - "timeline_test.dart"
Cohesion: 0.14
Nodes (13): code, invalidJson, MalformedTimelineFile, message, TimelineImportException, toString, unreadable, UnsupportedTimelineFormat (+5 more)

### Community 5 - "pubspec.yaml"
Cohesion: 0.08
Nodes (24): dependencies, flutter, mapbox_maps_flutter, maplibre, material_ui, description, dev_dependencies, flutter_lints (+16 more)

### Community 6 - "PLAN.md: Travel & Summit Tracker (working title)"
Cohesion: 0.09
Nodes (21): 0. How to use this file, 10. Data, 11. Privacy, safety and release rules, 12. Milestones, 13. Budget constraints, 14. What the planning agent should produce, 1. Product, 2. Plans and entitlements (+13 more)

### Community 7 - "status.dart"
Cohesion: 0.17
Nodes (9): all, color, dark, icon, light, of, pattern, StatusPattern (+1 more)

### Community 8 - "models.dart"
Cohesion: 0.10
Nodes (19): activities, Activity, end, endLat, endLng, lat, lng, parse (+11 more)

### Community 9 - "map_test_page.dart"
Cohesion: 0.04
Nodes (38): _advance, approximate, _areaControls, _areaIso, areas, areaStats, _areaSub, build (+30 more)

### Community 10 - "Design (Designer)"
Cohesion: 0.11
Nodes (18): Acceptance criteria, Build notes (Builder), Colour tokens (hex; contrast computed by WCAG formula), Components, Demo screen layout (DesignDemoScreen, in AppScaffold, scrolls), Design (Designer), Developer sign-off, Goal (+10 more)

### Community 11 - "app_text_field.dart"
Cohesion: 0.13
Nodes (11): AppTextField, build, controller, enabled, errorText, helperText, keyboardType, label (+3 more)

### Community 12 - "T-015 theme-switch-glass-shatter"
Cohesion: 0.14
Nodes (13): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Round 2 (Tester), Round 3 (glass) (Tester) (+5 more)

### Community 13 - "app_card.dart"
Cohesion: 0.15
Nodes (11): actionLabel, AppCard, body, build, empty, emptyIcon, emptyMessage, onAction (+3 more)

### Community 14 - "PROJECT_CONTEXT.md"
Cohesion: 0.12
Nodes (15): Changelog (latest 10 only), Conventions, Decisions (settled in grilling), Deferred Recommendations, Design references, Design system (T-002 spec in the ticket; approved 2026-11-29), External steps (developer does), Goal (+7 more)

### Community 15 - "You are The CEO"
Cohesion: 0.15
Nodes (12): Delegation mode, External steps (stop list), Keep tokens low, Lessons, MVP first, Phase 0: Intake and grilling, Phase 1: Per-ticket pipeline, Rules (+4 more)

### Community 17 - "T-001 toolchain-setup"
Cohesion: 0.18
Nodes (10): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Free accounts the developer must create (CEO never creates accounts), Goal, Plan (Planner), Review verdict (Reviewer) (+2 more)

### Community 18 - "T-006 m0-timeline-parsers"
Cohesion: 0.18
Nodes (10): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Failing tests (Tester, tests first), Goal, Plan (Planner), Review verdict (Reviewer) (+2 more)

### Community 19 - "app_button.dart"
Cohesion: 0.18
Nodes (9): AppButton, AppButtonVariant, build, fullWidth, icon, label, loading, onPressed (+1 more)

### Community 20 - "spacing.dart"
Cohesion: 0.20
Nodes (8): iconSize, maxContentWidth, minTapTarget, Radii, s4, screenPadding, sm, Space

### Community 21 - "gen_brn_voronoi.dart"
Cohesion: 0.04
Nodes (54): area, b, best, bestD, bytes, cells, code, country (+46 more)

### Community 22 - "template.sh"
Cohesion: 0.14
Nodes (24): 1. Scope the procedure, 2. Map each stage's journey, 3. Author the wizard, 4. Verify and hand off, Process, Wizard, ask(), ask_secret() (+16 more)

### Community 23 - "T-005 m0-3d-route"
Cohesion: 0.14
Nodes (13): Acceptance criteria, Build notes (Builder), Build notes (Builder, 2026-11-30), Build notes round 2 (Builder, after device FAIL, 2026-11-30), Design (Designer), Design (Designer, wrote UI code, 2026-11-30), Design fix (Designer, 2026-11-30): async routes list, Developer sign-off (+5 more)

### Community 24 - "T-007 m0-report-go-no-go"
Cohesion: 0.20
Nodes (9): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer), T-007 m0-report-go-no-go (+1 more)

### Community 25 - "T-008 m1-database-and-access-rules"
Cohesion: 0.20
Nodes (9): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer), T-008 m1-database-and-access-rules (+1 more)

### Community 26 - "T-009 m1-local-db-and-guest-mode"
Cohesion: 0.20
Nodes (9): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer), T-009 m1-local-db-and-guest-mode (+1 more)

### Community 27 - "T-010 m1-country-logging"
Cohesion: 0.20
Nodes (9): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer), T-010 m1-country-logging (+1 more)

### Community 28 - "T-011 m1-sign-in-and-sync"
Cohesion: 0.20
Nodes (9): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer), T-011 m1-sign-in-and-sync (+1 more)

### Community 29 - "T-012 m1-private-photos"
Cohesion: 0.20
Nodes (9): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer), T-012 m1-private-photos (+1 more)

### Community 30 - "T-013 m1-export-and-delete"
Cohesion: 0.20
Nodes (9): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer), T-013 m1-export-and-delete (+1 more)

### Community 31 - "T-014 m1-beta-apk-release"
Cohesion: 0.20
Nodes (9): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer), T-014 m1-beta-apk-release (+1 more)

### Community 32 - "T-000 <title>"
Cohesion: 0.20
Nodes (9): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer), T-000 <title> (+1 more)

### Community 33 - "status_chip.dart"
Cohesion: 0.22
Nodes (6): build, label, onTap, selected, status, StatusChip

### Community 34 - "UI craft"
Cohesion: 0.25
Nodes (7): 1. Process (do in order, never skip), 2. Motion budget (restraint is the rule), 3. GSAP, 4. Lenis smooth scroll (use sparingly), 5. React Bits (animated components), 6. Never, UI craft

### Community 35 - "area_clip_test.dart"
Cohesion: 0.10
Nodes (19): best, cases, _country, decodeAreas, dx, _edgeDist, _eps, files (+11 more)

### Community 36 - "theme.dart"
Cohesion: 0.25
Nodes (5): base, buildTheme, c, copyWith, textTheme

### Community 37 - "theme_controller.dart"
Cohesion: 0.29
Nodes (3): _mode, setMode, ThemeController

### Community 38 - "StatelessWidget"
Cohesion: 0.18
Nodes (10): DesignDemoScreen, _CreditSheet, _ErrorBanner, _NoteChip, _StatsPanel, _Banner, _Legend, _SliderRow (+2 more)

### Community 39 - "common.mjs"
Cohesion: 0.19
Nodes (23): Review verdict (Reviewer), loadLand(), areaId(), ASSETS, die(), download(), fnv1a(), HOSTS (+15 more)

### Community 40 - "format_detector.dart"
Cohesion: 0.40
Nodes (4): detect, isIosSegmentList, TimelineFormat, TimelineFormatDetector

### Community 41 - "analysis_options.yaml"
Cohesion: 0.50
Nodes (3): analyzer, exclude, include

### Community 42 - "context7"
Cohesion: 0.50
Nodes (3): npx, context7, @upstash/context7-mcp

### Community 45 - "CustomPainter"
Cohesion: 0.50
Nodes (3): GlassPainter, _SwatchPainter, _LinePainter

### Community 60 - "natural_edges.dart"
Cohesion: 0.06
Nodes (31): canon, cells, countryArea, _displace, dx, eps, ex, flip (+23 more)

### Community 61 - "T-004 m0-areas-and-rough-shapes"
Cohesion: 0.09
Nodes (21): Acceptance criteria, Build notes (Builder), Build notes (Builder, Part A, change request: natural edges), Build notes (Builder, Part A, round 1), Build notes (Builder, Part A, round 2), Build notes Part B (Builder, 2026-11-30), Design (Designer), Design fix Part B (Designer, after device test) (+13 more)

### Community 62 - "mapbox_probe.dart"
Cohesion: 0.07
Nodes (26): _applyColors, _applyProjection, _brightness, build, dispose, _disposed, _error, _globe (+18 more)

### Community 63 - "geo_types.dart"
Cohesion: 0.07
Nodes (25): approximate, Area, areas, AreaSet, _byId, extraPolygons, hashCode, holes (+17 more)

### Community 64 - "maplibre_probe.dart"
Cohesion: 0.03
Nodes (56): _addHatch, _apply, _applyColors, _approx, areas, attach, _b, _brightness (+48 more)

### Community 65 - "clip.dart"
Cohesion: 0.11
Nodes (18): clip, clipHalfPlane, clipRing, clipRings, cross, _cut, enters, _forEachEdge (+10 more)

### Community 66 - "country_layer.dart"
Cohesion: 0.09
Nodes (22): codes, _countries, countries50mAsset, countriesAsset, countriesLayerId, countriesOpacity, countriesSourceId, expr (+14 more)

### Community 67 - "mapbox_route3d.dart"
Cohesion: 0.03
Nodes (60): _applyTerrain, _brightness, buildMap, _demId, dispose, _disposed, _emptyGeoJson, _error (+52 more)

### Community 68 - "m0_test.dart"
Cohesion: 0.13
Nodes (10): build, calls, dispose, err, error, main, onCountryTap, setProjection (+2 more)

### Community 69 - "timeline_importer.dart"
Cohesion: 0.18
Nodes (4): bytes, _import, importTimelineFile, json

### Community 70 - "app_pressable.dart"
Cohesion: 0.15
Nodes (11): border, build, child, createState, dimWhenDisabled, _down, fill, onTap (+3 more)

### Community 71 - "natural_edges_test.dart"
Cohesion: 0.15
Nodes (12): best, dx, _inCell, main, _manySites, out, _ringDist, _rings (+4 more)

### Community 72 - "T-017 m0-maplibre-custom-style"
Cohesion: 0.14
Nodes (13): Acceptance criteria, Build notes (Builder), Design (Designer), Design (Designer, wrote UI code), Design fix (Designer, after test round 1), Developer sign-off, Goal, Plan (CEO, from the research; planner skipped) (+5 more)

### Community 73 - "T-003 m0-map-provider-test"
Cohesion: 0.17
Nodes (11): Acceptance criteria, Build notes (Builder), Choice (CEO, from developer's Mapbox Account usage page, 2026-11-29; screenshot from the developer, not a link), Design (Designer, wrote UI code), Design fixes (Designer, after test round 2), Developer sign-off, Goal, Plan (Planner) (+3 more)

### Community 75 - "voronoi.dart"
Cohesion: 0.18
Nodes (10): Ring, box, out, pad, seen, uniq, voronoiAreas, voronoiAreasIn (+2 more)

### Community 76 - "typography.dart"
Cohesion: 0.18
Nodes (9): AppType, body, caption, display, family, label, _s, subtitle (+1 more)

### Community 78 - "T-016 m0-own-drawn-map-spike"
Cohesion: 0.17
Nodes (11): Acceptance criteria, Build notes (Builder), Design (Designer), Design (Designer, wrote UI code), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer) (+3 more)

### Community 79 - "ios_parser.dart"
Cohesion: 0.27
Nodes (5): AndroidTimelineParser, parse, IosTimelineParser, parse, TimelineParser

### Community 80 - "area_codec.dart"
Cohesion: 0.12
Nodes (13): _area, AreaFormatException, areaFormatVersion, decodeAreas, encodeAreas, extra, fromList, json (+5 more)

### Community 81 - "map_probe.dart"
Cohesion: 0.20
Nodes (6): build, dispose, error, onCountryTap, setProjection, setStatus

### Community 82 - "Wayfinder"
Cohesion: 0.15
Nodes (12): Decision tickets, Finish (hand off to the build pipeline), Fog of war, Mode 1: Chart the map, Mode 2: Work through the map, Out of scope, Plan, do not do, Refer by name (+4 more)

### Community 83 - "area_ui_test.dart"
Cohesion: 0.10
Nodes (17): a, build, calls, dispose, error, loadStats, main, onAreaTap (+9 more)

### Community 84 - "geo_assets_test.dart"
Cohesion: 0.20
Nodes (8): _asset, best, _distance, j, main, _neCountry, ring, _sources

### Community 85 - "package:summit_tracker/geo/geo.dart"
Cohesion: 0.18
Nodes (7): gz, main, sample, main, _inCell, main, _sumErr

### Community 86 - "polygon_math.dart"
Cohesion: 0.25
Nodes (6): inside, pointInPolygon, pointInRing, polygonArea, ringSignedArea, s

### Community 88 - "package:flutter_test/flutter_test.dart"
Cohesion: 0.10
Nodes (11): _check, main, main, _features, json, main, _set, main (+3 more)

### Community 89 - "geo_types.dart"
Cohesion: 0.29
Nodes (5): areaId, h, key, shapeAreaId, voronoiSiteId

### Community 90 - "theme_switch_test.dart"
Cohesion: 0.17
Nodes (9): brightness, ensureVisible, harness, main, pump, rawTap, shatter, tap (+1 more)

### Community 91 - "area_layer.dart"
Cohesion: 0.11
Nodes (14): StatusKind, areaAssets, _areaSets, areasToGeoJson, extraLandColor, extraLandFilter, features, iso3OfAreaId (+6 more)

### Community 92 - "gen_timeline_fixture.dart"
Cohesion: 0.29
Nodes (6): b, buildLargeAndroid, i, main, n, out

### Community 93 - "app_scaffold.dart"
Cohesion: 0.22
Nodes (6): AppScaffold, backLabel, body, build, title, String

### Community 94 - "Map: <effort title>"
Cohesion: 0.29
Nodes (6): Decisions so far, Destination, Map: <effort title>, Not yet specified, Notes, Out of scope

### Community 95 - "route_data.dart"
Cohesion: 0.04
Nodes (47): a, _bad, bearing, clampReplayZoom, coords, cross, d, _deg (+39 more)

### Community 96 - "MapProbe"
Cohesion: 0.40
Nodes (5): MapProbe, MapboxProbe, MapLibreProbe, _Probe, FakeProbe

### Community 98 - "route3d_page_test.dart"
Cohesion: 0.05
Nodes (39): MapboxRoute3d, buildMap, dispose, error, id, note, replay, replaying (+31 more)

### Community 99 - "area_view_controller.dart"
Cohesion: 0.13
Nodes (12): approximate, AreaLoadStats, AreaTap, AreaViewController, count, loadStats, name, onAreaTap (+4 more)

### Community 100 - "hatch_tile.dart"
Cohesion: 0.13
Nodes (13): build, buildHatchTile, endRecording, fill, _gap, HatchSwatch, hatchTileSize, p (+5 more)

### Community 102 - "route3d_page.dart"
Cohesion: 0.06
Nodes (29): build, _clear, color, controller, createState, dashed, dispose, divisions (+21 more)

### Community 103 - "package:material_ui/material_ui.dart"
Cohesion: 0.22
Nodes (5): main, wrap, main, kinds, main

### Community 104 - "frame_stats.dart"
Cohesion: 0.25
Nodes (5): count, FrameStats, over8, p99, _pct

### Community 105 - "legacy_report.mjs"
Cohesion: 0.13
Nodes (15): entry, { legacy_ids, report }, name, srcFile, loadPrevious(), prefixOf(), previousAssetAreas(), previousFor() (+7 more)

### Community 107 - "T-018 m1-legacy-area-ids"
Cohesion: 0.13
Nodes (20): Acceptance criteria, Build notes (Builder), Build notes (Builder, 2026-11-30), Design (Designer), Developer sign-off, Failing tests (Tester, tests first, 2026-11-30), Fix round 2 (Builder, checked by the CEO, 2026-11-30), Fix round (Builder, checked by the CEO, 2026-11-30) (+12 more)

### Community 108 - "area_credit.dart"
Cohesion: 0.29
Nodes (3): areaCredit, areaCreditFrom, areaCreditText

### Community 109 - "clip_adm2.mjs"
Cohesion: 0.19
Nodes (21): assetRe, bboxOf(), clipAndFill(), close(), hits(), iso, key(), loadDistricts() (+13 more)

### Community 110 - "motion.dart"
Cohesion: 0.20
Nodes (8): base, enter, exit, fast, Motion, of, shatter, slow

### Community 111 - "ref_node_fs"
Cohesion: 0.22
Nodes (3): steps, [platform, out = '.shots', name = 'screen'], [url, out = '.shots', name = 'page']

### Community 112 - "overlap.mjs"
Cohesion: 0.36
Nodes (3): bbox(), overlapPairs(), polyArea()

### Community 113 - "package.json"
Cohesion: 0.33
Nodes (6): polygon-clipping, description, devDependencies, polygon-clipping@^0.15.7, name, private

### Community 114 - "geo_fixtures.dart"
Cohesion: 0.29
Nodes (6): grid, lShape, lSites, rect, square, totalArea

### Community 115 - "legacy_ids_test.dart"
Cohesion: 0.33
Nodes (4): files, main, newest, withLegacy

## Knowledge Gaps
- **886 isolated node(s):** `_thumb`, `_target`, `_pending`, `_items`, `_gap` (+881 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1322 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **24 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `app_scaffold.dart` to `maplibre_probe.dart`, `map_test_page.dart`, `app_text_field.dart`, `app_card.dart`, `gen_brn_voronoi.dart`?**
  _High betweenness centrality (0.014) - this node is a cross-community bridge._
- **What connects `_thumb`, `_target`, `_pending` to the rest of the system?**
  _886 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `shatter_transition.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.024096385542168676 - nodes in this community are weakly interconnected._
- **Why does `FrameStats` connect `frame_stats.dart` to `map_test_page.dart`, `route3d_page.dart`?**
  _High betweenness centrality (0.003) - this node is a cross-community bridge._
- **Should `design_demo_screen.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.056910569105691054 - nodes in this community are weakly interconnected._
- **Why does `Pt` connect `geo_types.dart` to `gen_brn_voronoi.dart`?**
  _High betweenness centrality (0.003) - this node is a cross-community bridge._
- **Should `geo_parse.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.11764705882352941 - nodes in this community are weakly interconnected._