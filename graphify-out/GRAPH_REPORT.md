# Graph Report - Been  (2026-11-29)

## Corpus Check
- 120 files · ~44,275 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 20 file(s) not represented in the graph (top: .xml 7, (none) 3, .gz 3)

## Summary
- 1189 nodes · 1407 edges · 98 communities (75 shown, 23 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS · INFERRED: 2 edges (avg confidence: 0.95)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `dddf72d2`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- shatter_transition.dart
- design_demo_screen.dart
- geo_parse.dart
- status.dart
- timeline_test.dart
- pubspec.yaml
- PLAN.md: Travel & Summit Tracker (working title)
- colors.dart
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
- T-004 m0-areas-and-rough-shapes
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
- app_scaffold.dart
- theme.dart
- theme_controller.dart
- StatelessWidget
- fetch_adm2.mjs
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
- own_map_page.dart
- mapbox_probe.dart
- geo_types.dart
- maplibre_probe.dart
- clip.dart
- country_layer.dart
- paint_styles.dart
- m0_test.dart
- timeline_importer.dart
- app_pressable.dart
- natural_edges_test.dart
- theme_switch_test.dart
- T-003 m0-map-provider-test
- package:material_ui/material_ui.dart
- voronoi.dart
- own_map_factory.dart
- main.dart
- T-016 m0-own-drawn-map-spike
- ios_parser.dart
- area_codec.dart
- map_probe.dart
- own_map_controller.dart
- errors.dart
- geo_assets_test.dart
- package:summit_tracker/geo/geo.dart
- polygon_math.dart
- area_codec_test.dart
- geo_types.dart
- package:flutter_test/flutter_test.dart
- geo_fixtures.dart
- gen_timeline_fixture.dart
- ../design/design.dart
- dart:convert
- dart:io
- MapProbe
- setMapError

## God Nodes (most connected - your core abstractions)
1. `PLAN.md: Travel & Summit Tracker (working title)` - 16 edges
2. `PROJECT_CONTEXT` - 13 edges
3. `T-004 m0-areas-and-rough-shapes` - 13 edges
4. `die()` - 11 edges
5. `You are The CEO` - 11 edges
6. `T-003 m0-map-provider-test` - 11 edges
7. `main()` - 10 edges
8. `T-016 m0-own-drawn-map-spike` - 10 edges
9. `T-001 toolchain-setup` - 10 edges
10. `T-006 m0-timeline-parsers` - 10 edges

## Surprising Connections (you probably didn't know these)
- `Review verdict (Reviewer)` --references--> `fnv1a()`  [INFERRED]
  tickets/T-004-m0-areas-and-rough-shapes.md → tool/geo/fetch_adm2.mjs
- `Review verdict (Reviewer)` --references--> `areaId()`  [INFERRED]
  tickets/T-004-m0-areas-and-rough-shapes.md → tool/geo/fetch_adm2.mjs
- `FakeProbe` --inherits--> `MapProbe`  [EXTRACTED]
  test/m0/m0_test.dart → lib/m0/map_probe.dart
- `MapboxProbe` --implements--> `MapProbe`  [EXTRACTED]
  lib/m0/mapbox_probe.dart → lib/m0/map_probe.dart
- `MapLibreProbe` --implements--> `MapProbe`  [EXTRACTED]
  lib/m0/maplibre_probe.dart → lib/m0/map_probe.dart

## Import Cycles
- None detected.

## Communities (98 total, 23 thin omitted)

### Community 0 - "shatter_transition.dart"
Cohesion: 0.02
Nodes (71): a, abs, _base, box, build, buildShards, _c, capture (+63 more)

### Community 1 - "design_demo_screen.dart"
Cohesion: 0.07
Nodes (21): AppPressable, _AppPressableState, ShatterTransition, ShatterTransitionState, build, createState, _gap, _go (+13 more)

### Community 2 - "geo_parse.dart"
Cohesion: 0.12
Nodes (16): activities, _degrees, _fromMs, _geoUri, lat, LatLng, lng, m (+8 more)

### Community 3 - "status.dart"
Cohesion: 0.17
Nodes (9): all, color, dark, icon, light, of, pattern, StatusPattern (+1 more)

### Community 4 - "timeline_test.dart"
Cohesion: 0.22
Nodes (5): expectTrip, _fx, _json, main, _t

### Community 5 - "pubspec.yaml"
Cohesion: 0.08
Nodes (24): dependencies, flutter, mapbox_maps_flutter, maplibre, material_ui, description, dev_dependencies, flutter_lints (+16 more)

### Community 6 - "PLAN.md: Travel & Summit Tracker (working title)"
Cohesion: 0.09
Nodes (21): 0. How to use this file, 10. Data, 11. Privacy, safety and release rules, 12. Milestones, 13. Budget constraints, 14. What the planning agent should produce, 1. Product, 2. Plans and entitlements (+13 more)

### Community 7 - "colors.dart"
Cohesion: 0.05
Nodes (36): AppColors, background, brightness, contrastRatio, dark, error, focusRing, forBrightness (+28 more)

### Community 8 - "models.dart"
Cohesion: 0.10
Nodes (19): activities, Activity, end, endLat, endLng, lat, lng, parse (+11 more)

### Community 9 - "map_test_page.dart"
Cohesion: 0.05
Nodes (29): count, FrameStats, over8, p99, _pct, MapProviderKind, build, _choice (+21 more)

### Community 10 - "Design (Designer)"
Cohesion: 0.11
Nodes (18): Acceptance criteria, Build notes (Builder), Colour tokens (hex; contrast computed by WCAG formula), Components, Demo screen layout (DesignDemoScreen, in AppScaffold, scrolls), Design (Designer), Developer sign-off, Goal (+10 more)

### Community 11 - "app_text_field.dart"
Cohesion: 0.14
Nodes (10): build, controller, enabled, errorText, helperText, keyboardType, label, onChanged (+2 more)

### Community 12 - "T-015 theme-switch-glass-shatter"
Cohesion: 0.14
Nodes (13): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Round 2 (Tester), Round 3 (glass) (Tester) (+5 more)

### Community 13 - "app_card.dart"
Cohesion: 0.17
Nodes (10): actionLabel, body, build, empty, emptyIcon, emptyMessage, onAction, onTap (+2 more)

### Community 14 - "PROJECT_CONTEXT.md"
Cohesion: 0.14
Nodes (13): Changelog (latest 10 only), Conventions, Decisions (settled in grilling), Deferred Recommendations, Design references, Design system (T-002 spec in the ticket; approved 2026-11-29), External steps (developer does), Goal (+5 more)

### Community 15 - "You are The CEO"
Cohesion: 0.17
Nodes (11): Delegation mode, External steps (stop list), Keep tokens low, Lessons, MVP first, Phase 0: Intake and grilling, Phase 1: Per-ticket pipeline, Rules (+3 more)

### Community 17 - "T-001 toolchain-setup"
Cohesion: 0.18
Nodes (10): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Free accounts the developer must create (CEO never creates accounts), Goal, Plan (Planner), Review verdict (Reviewer) (+2 more)

### Community 18 - "T-006 m0-timeline-parsers"
Cohesion: 0.18
Nodes (10): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Failing tests (Tester, tests first), Goal, Plan (Planner), Review verdict (Reviewer) (+2 more)

### Community 19 - "app_button.dart"
Cohesion: 0.20
Nodes (8): AppButtonVariant, build, fullWidth, icon, label, loading, onPressed, variant

### Community 20 - "spacing.dart"
Cohesion: 0.20
Nodes (8): iconSize, maxContentWidth, minTapTarget, Radii, s4, screenPadding, sm, Space

### Community 21 - "gen_brn_voronoi.dart"
Cohesion: 0.05
Nodes (37): adm0, adm0File, b, best, bestD, bytes, cells, country (+29 more)

### Community 22 - "T-004 m0-areas-and-rough-shapes"
Cohesion: 0.15
Nodes (12): Acceptance criteria, Build notes (Builder), Build notes (Builder, Part A, change request: natural edges), Build notes (Builder, Part A, round 1), Build notes (Builder, Part A, round 2), Design (Designer), Developer sign-off, Failing tests (Tester, Part A) (+4 more)

### Community 23 - "T-005 m0-3d-route"
Cohesion: 0.20
Nodes (9): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer), T-005 m0-3d-route (+1 more)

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
Cohesion: 0.25
Nodes (5): build, label, onTap, selected, status

### Community 34 - "UI craft"
Cohesion: 0.25
Nodes (7): 1. Process (do in order, never skip), 2. Motion budget (restraint is the rule), 3. GSAP, 4. Lenis smooth scroll (use sparingly), 5. React Bits (animated components), 6. Never, UI craft

### Community 35 - "app_scaffold.dart"
Cohesion: 0.25
Nodes (4): backLabel, body, build, title

### Community 36 - "theme.dart"
Cohesion: 0.25
Nodes (5): base, buildTheme, c, copyWith, textTheme

### Community 37 - "theme_controller.dart"
Cohesion: 0.29
Nodes (3): _mode, setMode, ThemeController

### Community 38 - "StatelessWidget"
Cohesion: 0.18
Nodes (10): AppButton, AppCard, AppScaffold, AppTextField, StatusChip, DesignDemoScreen, _ErrorBanner, _StatsPanel (+2 more)

### Community 39 - "fetch_adm2.mjs"
Cohesion: 0.10
Nodes (29): steps, [platform, out = '.shots', name = 'screen'], [url, out = '.shots', name = 'page'], Review verdict (Reviewer), ASSETS, die(), download(), HOSTS (+21 more)

### Community 40 - "format_detector.dart"
Cohesion: 0.40
Nodes (4): detect, isIosSegmentList, TimelineFormat, TimelineFormatDetector

### Community 41 - "analysis_options.yaml"
Cohesion: 0.50
Nodes (3): analyzer, exclude, include

### Community 42 - "context7"
Cohesion: 0.50
Nodes (3): npx, context7, @upstash/context7-mcp

### Community 60 - "natural_edges.dart"
Cohesion: 0.06
Nodes (31): canon, cells, countryArea, _displace, dx, eps, ex, flip (+23 more)

### Community 61 - "own_map_page.dart"
Cohesion: 0.07
Nodes (26): build, _c, _choice, _clearStats, controller, createState, _cycle, dispose (+18 more)

### Community 62 - "mapbox_probe.dart"
Cohesion: 0.07
Nodes (26): _applyColors, _applyProjection, _brightness, build, dispose, _disposed, _error, _globe (+18 more)

### Community 63 - "geo_types.dart"
Cohesion: 0.07
Nodes (24): approximate, Area, areas, AreaSet, _byId, hashCode, holes, id (+16 more)

### Community 64 - "maplibre_probe.dart"
Cohesion: 0.08
Nodes (20): _applyColors, _brightness, build, dispose, _disposed, _error, _globe, globeNote (+12 more)

### Community 65 - "clip.dart"
Cohesion: 0.11
Nodes (18): clip, clipHalfPlane, clipRing, clipRings, cross, _cut, enters, _forEachEdge (+10 more)

### Community 66 - "country_layer.dart"
Cohesion: 0.11
Nodes (16): _countries, countriesAsset, countriesLayerId, countriesOpacity, countriesSourceId, expr, fallback, fillColorExpression (+8 more)

### Community 67 - "paint_styles.dart"
Cohesion: 0.11
Nodes (16): color, _dot, _dotRadius, _dotSpacing, _fill, _hatch, _hatchSpacing, icon (+8 more)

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

### Community 72 - "theme_switch_test.dart"
Cohesion: 0.17
Nodes (9): brightness, ensureVisible, harness, main, pump, rawTap, shatter, tap (+1 more)

### Community 73 - "T-003 m0-map-provider-test"
Cohesion: 0.17
Nodes (11): Acceptance criteria, Build notes (Builder), Choice (CEO, from developer's Mapbox Account usage page, 2026-11-29; screenshot from the developer, not a link), Design (Designer, wrote UI code), Design fixes (Designer, after test round 2), Developer sign-off, Goal, Plan (Planner) (+3 more)

### Community 74 - "package:material_ui/material_ui.dart"
Cohesion: 0.22
Nodes (5): main, wrap, main, kinds, main

### Community 75 - "voronoi.dart"
Cohesion: 0.18
Nodes (10): Ring, box, out, pad, seen, uniq, voronoiAreas, voronoiAreasIn (+2 more)

### Community 76 - "own_map_factory.dart"
Cohesion: 0.18
Nodes (9): OwnMapController, build, dispose, _error, onCountryTap, ownMapController, setGlobe, setStatus (+1 more)

### Community 77 - "main.dart"
Cohesion: 0.20
Nodes (7): build, createState, dispose, main, MainApp, _MainAppState, _theme

### Community 78 - "T-016 m0-own-drawn-map-spike"
Cohesion: 0.18
Nodes (10): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer), Rollback (+2 more)

### Community 79 - "ios_parser.dart"
Cohesion: 0.27
Nodes (5): AndroidTimelineParser, parse, IosTimelineParser, parse, TimelineParser

### Community 80 - "area_codec.dart"
Cohesion: 0.20
Nodes (8): areaFormatVersion, decodeAreas, encodeAreas, fromList, json, message, ring, toString

### Community 81 - "map_probe.dart"
Cohesion: 0.22
Nodes (6): build, dispose, error, onCountryTap, setProjection, setStatus

### Community 82 - "own_map_controller.dart"
Cohesion: 0.22
Nodes (6): build, dispose, error, onCountryTap, setGlobe, setStatus

### Community 83 - "errors.dart"
Cohesion: 0.28
Nodes (8): code, invalidJson, MalformedTimelineFile, message, TimelineImportException, toString, unreadable, UnsupportedTimelineFormat

### Community 84 - "geo_assets_test.dart"
Cohesion: 0.25
Nodes (5): _asset, best, _distance, main, _sources

### Community 85 - "package:summit_tracker/geo/geo.dart"
Cohesion: 0.29
Nodes (4): main, _inCell, main, _sumErr

### Community 86 - "polygon_math.dart"
Cohesion: 0.25
Nodes (6): inside, pointInPolygon, pointInRing, polygonArea, ringSignedArea, s

### Community 88 - "area_codec_test.dart"
Cohesion: 0.29
Nodes (4): AreaFormatException, gz, main, sample

### Community 89 - "geo_types.dart"
Cohesion: 0.29
Nodes (5): areaId, h, key, shapeAreaId, voronoiSiteId

### Community 91 - "geo_fixtures.dart"
Cohesion: 0.29
Nodes (6): grid, lShape, lSites, rect, square, totalArea

### Community 92 - "gen_timeline_fixture.dart"
Cohesion: 0.29
Nodes (6): b, buildLargeAndroid, i, main, n, out

### Community 93 - "../design/design.dart"
Cohesion: 0.33
Nodes (4): StatusKind, kind, Status, statusColor

### Community 96 - "MapProbe"
Cohesion: 0.50
Nodes (4): MapProbe, MapboxProbe, MapLibreProbe, FakeProbe

## Knowledge Gaps
- **605 isolated node(s):** `_thumb`, `_target`, `_pending`, `_items`, `_gap` (+600 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 947 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **23 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `maplibre_probe.dart` to `map_test_page.dart`, `gen_brn_voronoi.dart`, `own_map_page.dart`?**
  _High betweenness centrality (0.023) - this node is a cross-community bridge._
- **What connects `_thumb`, `_target`, `_pending` to the rest of the system?**
  _605 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `shatter_transition.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.023809523809523808 - nodes in this community are weakly interconnected._
- **Why does `FrameStats` connect `map_test_page.dart` to `own_map_page.dart`?**
  _High betweenness centrality (0.011) - this node is a cross-community bridge._
- **Should `design_demo_screen.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.07258064516129033 - nodes in this community are weakly interconnected._
- **Why does `Pt` connect `geo_types.dart` to `gen_brn_voronoi.dart`?**
  _High betweenness centrality (0.006) - this node is a cross-community bridge._
- **Should `geo_parse.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.11764705882352941 - nodes in this community are weakly interconnected._