# Graph Report - Been  (2026-12-04)

## Corpus Check
- 270 files · ~164,587 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 23 file(s) not represented in the graph (top: .xml 7, .ttf 5, (none) 3)

## Summary
- 3192 nodes · 4258 edges · 271 communities (147 shown, 124 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS · INFERRED: 21 edges (avg confidence: 0.93)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `37c09e42`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- T-025 m1-screens-restyle
- timeline_importer.dart
- timeline_test.dart
- pubspec.yaml
- PLAN.md: Travel & Summit Tracker (working title)
- glass_sheet.dart
- models.dart
- Design (Designer)
- app_text_field.dart
- T-015 theme-switch-glass-shatter
- PROJECT_CONTEXT.md
- You are The CEO
- T-001 toolchain-setup
- T-006 m0-timeline-parsers
- VoidCallback
- gen_brn_voronoi.dart
- template.sh
- T-007 m0-report-go-no-go
- T-019 m1-globe-fill-50m
- T-008 m1-database-and-access-rules
- app_db.dart
- t020_logic_test.dart
- T-011 m1-sign-in-and-sync
- T-012 m1-private-photos
- T-013 m1-export-and-delete
- T-014 m1-beta-apk-release
- T-000 <title>
- country_sheet.dart
- UI craft
- area_clip_test.dart
- main.dart
- glass_tokens.dart
- common.mjs
- format_detector.dart
- analysis_options.yaml
- context7
- MainActivity.kt
- asd-ste100.md
- share_card.dart
- fakes.dart
- LESSONS.md
- README.md
- natural_edges.dart
- T-004 m0-areas-and-rough-shapes
- mapbox_probe.dart
- geo_types.dart
- maplibre_probe.dart
- clip.dart
- country_layer.dart
- t024_map_tab_test.dart
- natural_edges_test.dart
- T-017 m0-maplibre-custom-style
- T-003 m0-map-provider-test
- MapLibre style (T-017)
- voronoi.dart
- schema_v1.dart
- SOURCES.md
- T-016 m0-own-drawn-map-spike
- T-009 m1-local-db-and-guest-mode
- t021_logic_test.dart
- map_tab.dart
- Wayfinder
- package:material_ui/material_ui.dart
- glass.dart
- geo_assets_test.dart
- polygon_math.dart
- geo_types.dart
- tables.dart
- map_session.dart
- t021_views_test.dart
- T-010 m1-country-logging
- Map: <effort title>
- helpers.dart
- MapProbe
- @visibleForTesting
- area_view_controller.dart
- hatch_tile.dart
- DECISION_TEMPLATE.md
- t023_views_test.dart
- legacy_report.mjs
- T-018 m1-legacy-area-ids
- package:flutter_test/flutter_test.dart
- clip_adm2.mjs
- T-005 m0-3d-route
- legacy_report.test.mjs
- MAP.md
- overlap.mjs
- settings_tab.dart
- quick_pick_screen.dart
- drift_places_repository.dart
- places_repository.dart
- guest_test.dart
- guest.dart
- Table
- AreaMark
- t023_shots_test.dart
- t021_main_wiring_test.dart
- stats.dart
- status_filter_chips.dart
- stats_tab.dart
- t025_shots_test.dart
- app_scope.dart
- map_tab_view.dart
- country_search.dart
- stats_tab_view.dart
- pill_chip.dart
- State
- bootstrap.dart
- migration_test.dart
- area_layer.dart
- settings_service.dart
- country_sheet_rules.dart
- quick_pick_page.dart
- T-020 m1-search-stats-settings
- shell.dart
- screenshot-to-code (for the Designer)
- share_flow.dart
- settings_tab_view.dart
- bottom_pill.dart
- t022_shots_test.dart
- geo_parse.dart
- press.dart
- country_edit.dart
- t022_glass_bench_main.dart
- D-004 Dark liquid-glass design system (spec)
- share_page.dart
- list_row.dart
- T-024 m1-green-map
- build_tiles.py
- build_world_simple.mjs
- T-021 m1-quick-pick-share-backup
- T-022 m1-glass-design-system
- T-023 m1-map-screen-navigation
- T-026 m1-share-card-glass
- T-027 m1-status-filters
- T-028 m1-bulk-pick-again
- StatelessWidget
- quick_pick_logic.dart
- T-029 m1-lived-as-been-no-dots
- t024_shots_test.dart
- T-030 m1-sheet-drag
- trip_marker.dart
- Map
- PlaceStatus
- _Inflated
- T
- _GlassFilter
- _RenderGlass
- grilling-round1.md
- research-green-map.md
- research-liquid-glass.md
- _TapCatcher
- dart:async
- geo_fixtures.dart
- package:drift/native.dart
- green_tiles.dart
- t027_shots_test.dart
- area_credit.dart
- area_codec.dart
- country_search_page.dart
- data_helpers.dart
- dart:io
- package:material_ui/material_ui.dart
- Green map tiles (T-024)
- green/SOURCES.md
- pan_measure.sh

## God Nodes (most connected - your core abstractions)
1. `T-004 m0-areas-and-rough-shapes` - 22 edges
2. `T-010 m1-country-logging` - 21 edges
3. `T-005 m0-3d-route` - 19 edges
4. `T-009 m1-local-db-and-guest-mode` - 17 edges
5. `PROJECT_CONTEXT` - 16 edges
6. `main()` - 16 edges
7. `die()` - 16 edges
8. `PLAN.md: Travel & Summit Tracker (working title)` - 16 edges
9. `ringArea()` - 15 edges
10. `T-018 m1-legacy-area-ids` - 14 edges

## Surprising Connections (you probably didn't know these)
- `Fix round 2 (Builder, checked by the CEO, 2026-11-30)` --references--> `previousFor()`  [INFERRED]
  tickets/T-018-m1-legacy-area-ids.DONE.md → tool/geo/legacy_report.mjs
- `Build notes (Builder)` --references--> `ringArea()`  [INFERRED]
  tickets/T-023-m1-map-screen-navigation.DONE.md → tool/geo/common.mjs
- `Review verdict (Reviewer)` --references--> `previousFor()`  [INFERRED]
  tickets/T-018-m1-legacy-area-ids.DONE.md → tool/geo/legacy_report.mjs
- `Plan (CEO, 2026-11-30; planner skipped: goal is clear; no phone needed)` --references--> `matchAreas()`  [INFERRED]
  tickets/T-018-m1-legacy-area-ids.DONE.md → tool/geo/legacy_ids.mjs
- `Fix round (Builder, checked by the CEO, 2026-11-30)` --references--> `buildLegacy()`  [INFERRED]
  tickets/T-018-m1-legacy-area-ids.DONE.md → tool/geo/legacy_report.mjs

## Import Cycles
- None detected.

## Communities (271 total, 124 thin omitted)

### Community 0 - "T-025 m1-screens-restyle"
Cohesion: 0.14
Nodes (13): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Phase 1 build (Designer, 2026-12-04), Phase 2 build (Builder opus, 2026-12-04), Plan (Planner) (+5 more)

### Community 2 - "timeline_importer.dart"
Cohesion: 0.13
Nodes (9): AndroidTimelineParser, parse, IosTimelineParser, parse, TimelineParser, bytes, _import, importTimelineFile (+1 more)

### Community 4 - "timeline_test.dart"
Cohesion: 0.15
Nodes (13): code, invalidJson, MalformedTimelineFile, message, TimelineImportException, toString, unreadable, UnsupportedTimelineFormat (+5 more)

### Community 5 - "pubspec.yaml"
Cohesion: 0.06
Nodes (33): dependencies, drift, drift_flutter, flutter, mapbox_maps_flutter, maplibre, material_ui, path_provider (+25 more)

### Community 6 - "PLAN.md: Travel & Summit Tracker (working title)"
Cohesion: 0.09
Nodes (22): 0. How to use this file, 10. Data, 11. Privacy, safety and release rules, 12. Milestones, 13. Budget constraints, 14. What the planning agent should produce, 1. Product, 2. Plans and entitlements (+14 more)

### Community 7 - "glass_sheet.dart"
Cohesion: 0.03
Nodes (51): _at, band, bandLimit, barrierColor, barrierDismissible, barrierLabel, build, builder (+43 more)

### Community 8 - "models.dart"
Cohesion: 0.10
Nodes (19): activities, Activity, end, endLat, endLng, lat, lng, parse (+11 more)

### Community 10 - "Design (Designer)"
Cohesion: 0.11
Nodes (18): Acceptance criteria, Build notes (Builder), Colour tokens (hex; contrast computed by WCAG formula), Components, Demo screen layout (DesignDemoScreen, in AppScaffold, scrolls), Design (Designer), Developer sign-off, Goal (+10 more)

### Community 11 - "app_text_field.dart"
Cohesion: 0.09
Nodes (17): AppTextField, autofocus, build, controller, enabled, errorText, helperText, hintText (+9 more)

### Community 12 - "T-015 theme-switch-glass-shatter"
Cohesion: 0.14
Nodes (13): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Round 2 (Tester), Round 3 (glass) (Tester) (+5 more)

### Community 14 - "PROJECT_CONTEXT.md"
Cohesion: 0.12
Nodes (16): Changelog (latest 10 only), Conventions, Decisions (settled in grilling), Deferred Recommendations, Design references, Design system, External steps (developer does), Goal (+8 more)

### Community 15 - "You are The CEO"
Cohesion: 0.13
Nodes (14): Delegation mode, External steps (stop list), Keep tokens low, Lessons, MVP first, New chat per milestone, Phase 0: Intake and grilling, Phase 1: Per-ticket pipeline (+6 more)

### Community 17 - "T-001 toolchain-setup"
Cohesion: 0.18
Nodes (10): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Free accounts the developer must create (CEO never creates accounts), Goal, Plan (Planner), Review verdict (Reviewer) (+2 more)

### Community 18 - "T-006 m0-timeline-parsers"
Cohesion: 0.18
Nodes (10): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Failing tests (Tester, tests first), Goal, Plan (Planner), Review verdict (Reviewer) (+2 more)

### Community 19 - "VoidCallback"
Cohesion: 0.08
Nodes (20): BootstrapErrorView, build, onRetry, AppButton, AppButtonVariant, autofocus, build, fullWidth (+12 more)

### Community 21 - "gen_brn_voronoi.dart"
Cohesion: 0.04
Nodes (54): area, b, best, bestD, bytes, cells, code, country (+46 more)

### Community 22 - "template.sh"
Cohesion: 0.14
Nodes (24): 1. Scope the procedure, 2. Map each stage's journey, 3. Author the wizard, 4. Verify and hand off, Process, Wizard, ask(), ask_secret() (+16 more)

### Community 23 - "T-007 m0-report-go-no-go"
Cohesion: 0.11
Nodes (17): 1. Verdict per stack part, 2. Measured numbers (S24+, profile build, ms), 3. What M0 proved, and what it did not, 4. Risks, 5. Changes since the plan was written, 6. Decisions the developer must make now (recommended answers), Acceptance criteria, Build notes (Builder) (+9 more)

### Community 24 - "T-019 m1-globe-fill-50m"
Cohesion: 0.15
Nodes (12): Acceptance criteria, Build notes (Builder), Build notes (Builder, 2026-12-01), Design (Designer), Developer sign-off, Goal, Plan (CEO), Review verdict (Reviewer) (+4 more)

### Community 25 - "T-008 m1-database-and-access-rules"
Cohesion: 0.20
Nodes (9): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer), T-008 m1-database-and-access-rules (+1 more)

### Community 26 - "app_db.dart"
Cohesion: 0.05
Nodes (58): _, actualTableName, _alias, aliasedName, allSchemaEntities, allTables, areaId, _areaIdMeta (+50 more)

### Community 27 - "t020_logic_test.dart"
Cohesion: 0.06
Nodes (31): MapTabView, FakeRepo, main, deleteAll, _FailRepo, main, _names, text (+23 more)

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

### Community 33 - "country_sheet.dart"
Cohesion: 0.07
Nodes (23): build, createState, DetailsCallback, dispose, icon, iso3, _items, label (+15 more)

### Community 34 - "UI craft"
Cohesion: 0.25
Nodes (7): 1. Process (do in order, never skip), 2. Motion budget (restraint is the rule), 3. GSAP, 4. Lenis smooth scroll (use sparingly), 5. React Bits (animated components), 6. Never, UI craft

### Community 35 - "area_clip_test.dart"
Cohesion: 0.10
Nodes (19): best, cases, _country, decodeAreas, dx, _edgeDist, _eps, files (+11 more)

### Community 36 - "main.dart"
Cohesion: 0.07
Nodes (15): _boot, build, createState, dispose, _fontLicences, _greenPath, home, initState (+7 more)

### Community 38 - "glass_tokens.dart"
Cohesion: 0.02
Nodes (113): airplaneTilt, arrowLeft, arrowUpRight, base, been, bg, bgRaised, body (+105 more)

### Community 39 - "common.mjs"
Cohesion: 0.20
Nodes (22): Review verdict (Reviewer), areaId(), ASSETS, die(), download(), fnv1a(), HOSTS, parseJson() (+14 more)

### Community 40 - "format_detector.dart"
Cohesion: 0.40
Nodes (4): detect, isIosSegmentList, TimelineFormat, TimelineFormatDetector

### Community 41 - "analysis_options.yaml"
Cohesion: 0.50
Nodes (3): analyzer, exclude, include

### Community 42 - "context7"
Cohesion: 0.50
Nodes (3): npx, context7, @upstash/context7-mcp

### Community 45 - "share_card.dart"
Cohesion: 0.09
Nodes (17): build, _cache, centers, child, dotMaxSide, paint, _Panel, _path (+9 more)

### Community 46 - "fakes.dart"
Cohesion: 0.08
Nodes (22): build, calls, clear, dispose, disposed, err, error, failWith (+14 more)

### Community 60 - "natural_edges.dart"
Cohesion: 0.06
Nodes (31): canon, cells, countryArea, _displace, dx, eps, ex, flip (+23 more)

### Community 61 - "T-004 m0-areas-and-rough-shapes"
Cohesion: 0.09
Nodes (21): Acceptance criteria, Build notes (Builder), Build notes (Builder, Part A, change request: natural edges), Build notes (Builder, Part A, round 1), Build notes (Builder, Part A, round 2), Build notes Part B (Builder, 2026-11-30), Design (Designer), Design fix Part B (Designer, after device test) (+13 more)

### Community 62 - "mapbox_probe.dart"
Cohesion: 0.06
Nodes (30): _addPatternImages, _applyColors, _applyOrnaments, _applyPattern, _applyProjection, build, dispose, _disposed (+22 more)

### Community 63 - "geo_types.dart"
Cohesion: 0.07
Nodes (25): approximate, Area, areas, AreaSet, _byId, extraPolygons, hashCode, holes (+17 more)

### Community 64 - "maplibre_probe.dart"
Cohesion: 0.03
Nodes (69): _addHatch, _addPattern, _apply, _applyColors, _approx, areas, attach, bordersLayerId (+61 more)

### Community 65 - "clip.dart"
Cohesion: 0.11
Nodes (18): clip, clipHalfPlane, clipRing, clipRings, cross, _cut, enters, _forEachEdge (+10 more)

### Community 66 - "country_layer.dart"
Cohesion: 0.05
Nodes (41): addPatternImages, been, c, _clampGeometry, _clampRing, _codeFilter, codes, _countries (+33 more)

### Community 69 - "t024_map_tab_test.dart"
Cohesion: 0.15
Nodes (12): call, calls, db, fails, main, openSheet, pick, _Prep (+4 more)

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

### Community 76 - "schema_v1.dart"
Cohesion: 0.05
Nodes (32): actualTableName, _alias, aliasedName, allSchemaEntities, allTables, areaId, attachedDatabase, continent (+24 more)

### Community 78 - "T-016 m0-own-drawn-map-spike"
Cohesion: 0.17
Nodes (11): Acceptance criteria, Build notes (Builder), Design (Designer), Design (Designer, wrote UI code), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer) (+3 more)

### Community 79 - "T-009 m1-local-db-and-guest-mode"
Cohesion: 0.07
Nodes (29): bad, byId, centers, CONTINENT_FIX, EXTRA_COUNTED, fail(), iso3Of(), missing (+21 more)

### Community 80 - "t021_logic_test.dart"
Cohesion: 0.07
Nodes (21): ShareCard, ShareView, main, _shots, _card, _cardText, main, _marks (+13 more)

### Community 81 - "map_tab.dart"
Cohesion: 0.07
Nodes (20): MapSession, _backupEntries, _backupSeq, build, _checkBackup, _chooseMap, createState, didChangeDependencies (+12 more)

### Community 82 - "Wayfinder"
Cohesion: 0.15
Nodes (12): Decision tickets, Finish (hand off to the build pipeline), Fog of war, Mode 1: Chart the map, Mode 2: Work through the map, Out of scope, Plan, do not do, Refer by name (+4 more)

### Community 83 - "package:material_ui/material_ui.dart"
Cohesion: 0.05
Nodes (28): action, build, closeLabel, footer, GlassBanner, onClose, build, child (+20 more)

### Community 84 - "glass.dart"
Cohesion: 0.04
Nodes (47): alwaysNeedsCompositing, appear, attach, backdropKey, bend, blur, build, by (+39 more)

### Community 85 - "geo_assets_test.dart"
Cohesion: 0.10
Nodes (16): _asset, best, _distance, j, main, _neCountry, ring, _sources (+8 more)

### Community 86 - "polygon_math.dart"
Cohesion: 0.25
Nodes (6): inside, pointInPolygon, pointInRing, polygonArea, ringSignedArea, s

### Community 89 - "geo_types.dart"
Cohesion: 0.29
Nodes (5): areaId, h, key, shapeAreaId, voronoiSiteId

### Community 90 - "tables.dart"
Cohesion: 0.07
Nodes (23): areaId, continent, countryId, countsByDefault, createdAt, deletedAt, dirty, fromSql (+15 more)

### Community 91 - "map_session.dart"
Cohesion: 0.07
Nodes (23): active, _attach, dispose, _disposed, _error, flat, focus, _forwardError (+15 more)

### Community 92 - "t021_views_test.dart"
Cohesion: 0.09
Nodes (18): app, build, Counter, _CounterState, createState, main, n, small (+10 more)

### Community 93 - "T-010 m1-country-logging"
Cohesion: 0.09
Nodes (21): Acceptance criteria, Build notes (Builder), Build notes (Builder, 2026-12-01), Design (Designer), Design (Designer, wrote UI code, 2026-12-01), Developer sign-off, Fix round 1 (Designer + Builder, 2026-12-01), Fix round 2 (Builder, after review round 1, 2026-12-02) (+13 more)

### Community 94 - "Map: <effort title>"
Cohesion: 0.29
Nodes (6): Decisions so far, Destination, Map: <effort title>, Not yet specified, Notes, Out of scope

### Community 95 - "helpers.dart"
Cohesion: 0.07
Nodes (25): app, closeDb, done, expectLater, expectTargets, fakeSearch, h, host (+17 more)

### Community 96 - "MapProbe"
Cohesion: 0.50
Nodes (4): MapProbe, MapboxProbe, MapLibreProbe, FakeProbe

### Community 97 - "@visibleForTesting"
Cohesion: 0.40
Nodes (4): mapboxTintOpacity, setMapError, glassPaintedRect, glassRouteMoving

### Community 99 - "area_view_controller.dart"
Cohesion: 0.08
Nodes (19): approximate, AreaLoadStats, AreaTap, AreaViewController, count, loadStats, name, onAreaTap (+11 more)

### Community 100 - "hatch_tile.dart"
Cohesion: 0.12
Nodes (15): buildHatchTile, buildPatternTile, c, endRecording, first, _gap, h, hatchTileSize (+7 more)

### Community 103 - "t023_views_test.dart"
Cohesion: 0.08
Nodes (11): main, _app, _dim, main, _phone, _shell, _tab, main (+3 more)

### Community 105 - "legacy_report.mjs"
Cohesion: 0.27
Nodes (11): entry, { legacy_ids, report }, name, srcFile, loadPrevious(), prefixOf(), previousAssetAreas(), previousFor() (+3 more)

### Community 107 - "T-018 m1-legacy-area-ids"
Cohesion: 0.12
Nodes (20): Acceptance criteria, Build notes (Builder), Build notes (Builder, 2026-11-30), Design (Designer), Developer sign-off, Failing tests (Tester, tests first, 2026-11-30), Fix round 2 (Builder, checked by the CEO, 2026-11-30), Fix round (Builder, checked by the CEO, 2026-11-30) (+12 more)

### Community 108 - "package:flutter_test/flutter_test.dart"
Cohesion: 0.09
Nodes (18): features, main, prepared, raw, rings, _features, json, main (+10 more)

### Community 109 - "clip_adm2.mjs"
Cohesion: 0.18
Nodes (22): assetRe, bboxOf(), clipAndFill(), close(), hits(), iso, key(), loadDistricts() (+14 more)

### Community 110 - "T-005 m0-3d-route"
Cohesion: 0.10
Nodes (19): Acceptance criteria, Build notes (Builder), Build notes (Builder, 2026-11-30), Build notes round 2 (Builder, after device FAIL, 2026-11-30), Design (Designer), Design (Designer, wrote UI code, 2026-11-30), Design fix (Designer, 2026-11-30): async routes list, Design fix round 4 (Designer, 2026-12-01) (+11 more)

### Community 111 - "legacy_report.test.mjs"
Cohesion: 0.11
Nodes (7): steps, [platform, out = '.shots', name = 'screen'], [url, out = '.shots', name = 'page'], area(), repoSrc, script, sq()

### Community 112 - "MAP.md"
Cohesion: 0.08
Nodes (18): Answer, Question, Answer, Question, Answer, Question, Answer, Question (+10 more)

### Community 113 - "overlap.mjs"
Cohesion: 0.19
Nodes (9): polygon-clipping, bbox(), overlapPairs(), polyArea(), description, devDependencies, polygon-clipping@^0.15.7, name (+1 more)

### Community 114 - "settings_tab.dart"
Cohesion: 0.11
Nodes (14): build, _bulkAdd, _bulkOpen, createState, _deleteAll, _deleting, didChangeDependencies, dispose (+6 more)

### Community 117 - "quick_pick_screen.dart"
Cohesion: 0.09
Nodes (20): build, _busy, _close, createState, didChangeDependencies, _done, _existing, _finish (+12 more)

### Community 118 - "drift_places_repository.dart"
Cohesion: 0.11
Nodes (18): _checkCountry, clear, clearArea, _counted, _db, deleteAll, dirtyAreaMarks, dirtyRows (+10 more)

### Community 119 - "places_repository.dart"
Cohesion: 0.11
Nodes (18): clear, clearArea, deleteAll, dirtyAreaMarks, dirtyRows, exportJson, list, markSynced (+10 more)

### Community 120 - "guest_test.dart"
Cohesion: 0.12
Nodes (14): AppDb, DriftPlacesRepository, GuestService, PlacesRepository, _SlowRepo, db, fill, guest (+6 more)

### Community 121 - "guest.dart"
Cohesion: 0.20
Nodes (6): _db, dismissBackupPrompt, _get, guestId, _set, shouldPromptBackup

### Community 122 - "Table"
Cohesion: 0.24
Nodes (8): AreaMarks, Countries, Meta, Places, AreaMarks, Countries, Meta, Places

### Community 123 - "AreaMark"
Cohesion: 0.29
Nodes (8): AreaMark, AreaMarksCompanion, CountriesCompanion, Country, MetaCompanion, MetaEntry, Place, PlacesCompanion

### Community 124 - "t023_shots_test.dart"
Cohesion: 0.18
Nodes (10): b, _key, main, paint, pumpAndSettle, pumpWidget, runAsync, _shot (+2 more)

### Community 125 - "t021_main_wiring_test.dart"
Cohesion: 0.13
Nodes (11): _back, _boot, db, _end, main, pump, pumpWidget, settle (+3 more)

### Community 126 - "stats.dart"
Cohesion: 0.22
Nodes (7): build, continents, countries, percent, Stats, StatsText, total

### Community 127 - "status_filter_chips.dart"
Cohesion: 0.08
Nodes (23): filterMarks, fromPlace, kind, Status, statusColor, toPlaceStatus, all, build (+15 more)

### Community 128 - "stats_tab.dart"
Cohesion: 0.11
Nodes (15): build, createState, didChangeDependencies, dispose, _error, _onError, _share, _shareOpen (+7 more)

### Community 129 - "t025_shots_test.dart"
Cohesion: 0.05
Nodes (34): NumeralBlock, drag, main, pump, scrollAll, b, _key, main (+26 more)

### Community 130 - "app_scope.dart"
Cohesion: 0.20
Nodes (7): AppScope, of, services, updateShouldNotify, AppServices, MapChrome, GlassAppear

### Community 131 - "map_tab_view.dart"
Cohesion: 0.07
Nodes (24): _allShown, attributionStrip, banner, build, controlsBottom, createState, _dismissed, error (+16 more)

### Community 132 - "country_search.dart"
Cohesion: 0.17
Nodes (11): _accents, CountryHit, fold, hits, lower, out, _plain, q (+3 more)

### Community 133 - "stats_tab_view.dart"
Cohesion: 0.08
Nodes (22): build, continents, countries, error, _Figure, i, includeTerritories, index (+14 more)

### Community 134 - "pill_chip.dart"
Cohesion: 0.20
Nodes (9): build, compact, count, icon, iconColor, label, onTap, PillChip (+1 more)

### Community 135 - "State"
Cohesion: 0.18
Nodes (14): CountrySheetView, _CountrySheetViewState, MapTab, _MapTabState, _MessageBanner, _MessageBannerState, BottomPill, _BottomPillState (+6 more)

### Community 136 - "bootstrap.dart"
Cohesion: 0.17
Nodes (9): bootstrap, centers, centersAsset, countriesAsset, countryNames, db, guest, repo (+1 more)

### Community 138 - "area_layer.dart"
Cohesion: 0.11
Nodes (14): areaAssets, _areaSets, areasToGeoJson, extraLandColor, extraLandFilter, features, iso3OfAreaId, jsonEncode (+6 more)

### Community 139 - "settings_service.dart"
Cohesion: 0.17
Nodes (9): async, _db, _get, _set, setIncludeTerritories, setMapLook, setQuickPickDone, SettingsService (+1 more)

### Community 140 - "country_sheet_rules.dart"
Cohesion: 0.20
Nodes (9): bad, max, maxNotes, maxVisits, minYear, notesCounterAt, t, y (+1 more)

### Community 142 - "quick_pick_page.dart"
Cohesion: 0.11
Nodes (17): build, busy, existing, _LockedRow, onDone, onSkip, onTap, onToggle (+9 more)

### Community 143 - "T-020 m1-search-stats-settings"
Cohesion: 0.20
Nodes (9): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer), T-020 m1-search-stats-settings (+1 more)

### Community 144 - "shell.dart"
Cohesion: 0.15
Nodes (11): build, createState, dim, _index, initialIndex, mapTab, pillTop, settingsTab (+3 more)

### Community 145 - "screenshot-to-code (for the Designer)"
Cohesion: 0.40
Nodes (4): Rules, screenshot-to-code (for the Designer), Steps, When to use it

### Community 146 - "share_flow.dart"
Cohesion: 0.08
Nodes (22): boundary, build, _busy, captureCard, _centers, createState, didChangeDependencies, _error (+14 more)

### Community 147 - "settings_tab_view.dart"
Cohesion: 0.10
Nodes (18): build, confirmDeleteAll, deleting, false, _Header, includeTerritories, ok, onBulkAdd (+10 more)

### Community 149 - "bottom_pill.dart"
Cohesion: 0.06
Nodes (25): build, createState, defaultTabs, didUpdateWidget, dispose, height, heightOf, index (+17 more)

### Community 150 - "t022_shots_test.dart"
Cohesion: 0.05
Nodes (33): StatusSwatch, WorldPainter, DashedRing, _FrostPainter, _FakeMap, _FakeGreenMap, _FakeMap, _FakeMap (+25 more)

### Community 151 - "geo_parse.dart"
Cohesion: 0.12
Nodes (16): activities, _degrees, _fromMs, _geoUri, lat, LatLng, lng, m (+8 more)

### Community 152 - "press.dart"
Cohesion: 0.13
Nodes (13): autofocus, build, child, createState, _down, label, onTap, Press (+5 more)

### Community 153 - "country_edit.dart"
Cohesion: 0.13
Nodes (11): clear, CountryEdit, details, iso3, _notes, _queue, _repo, _run (+3 more)

### Community 157 - "t022_glass_bench_main.dart"
Cohesion: 0.15
Nodes (12): _Bench, _BenchState, build, createState, dispose, loadGlass, main, _map (+4 more)

### Community 158 - "D-004 Dark liquid-glass design system (spec)"
Cohesion: 0.14
Nodes (13): 10. Fallback, 11. Measured (S24+, profile, 5 s map pan per view, ms), 12. Open for the build, 1. Palette, 2. Status (never colour alone), 3. Type (Outfit, OFL, static 200/300/400/500, ~191 KB), 4. Spacing, radius, lines, 5. Icons (+5 more)

### Community 159 - "share_page.dart"
Cohesion: 0.08
Nodes (16): build, busy, captureKey, card, defaultShown, error, _noToggle, onShare (+8 more)

### Community 160 - "list_row.dart"
Cohesion: 0.07
Nodes (22): AppScaffold, background, backLabel, body, build, title, build, icon (+14 more)

### Community 161 - "T-024 m1-green-map"
Cohesion: 0.20
Nodes (9): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer), T-024 m1-green-map (+1 more)

### Community 162 - "build_tiles.py"
Cohesion: 0.09
Nodes (13): band(), darken(), grade(), main(), mask(), merc_lat(), polygons(), self_check() (+5 more)

### Community 163 - "build_world_simple.mjs"
Cohesion: 0.22
Nodes (7): lines, missing, ne, ringToInts(), rows, shapes, simplify()

### Community 164 - "T-021 m1-quick-pick-share-backup"
Cohesion: 0.20
Nodes (9): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer), T-021 m1-quick-pick-share-backup (+1 more)

### Community 165 - "T-022 m1-glass-design-system"
Cohesion: 0.20
Nodes (9): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer), T-022 m1-glass-design-system (+1 more)

### Community 166 - "T-023 m1-map-screen-navigation"
Cohesion: 0.20
Nodes (9): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer), T-023 m1-map-screen-navigation (+1 more)

### Community 167 - "T-026 m1-share-card-glass"
Cohesion: 0.20
Nodes (9): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer), T-026 m1-share-card-glass (+1 more)

### Community 168 - "T-027 m1-status-filters"
Cohesion: 0.20
Nodes (9): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer), T-027 m1-status-filters (+1 more)

### Community 169 - "T-028 m1-bulk-pick-again"
Cohesion: 0.20
Nodes (9): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer), T-028 m1-bulk-pick-again (+1 more)

### Community 170 - "StatelessWidget"
Cohesion: 0.07
Nodes (29): _StepButton, MapLook, build, failedText, GreenPrep, icon, live, look (+21 more)

### Community 171 - "quick_pick_logic.dart"
Cohesion: 0.22
Nodes (6): added, applyQuickPick, by, QuickPickRow, QuickPickSection, quickPickSections

### Community 172 - "T-029 m1-lived-as-been-no-dots"
Cohesion: 0.20
Nodes (9): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer), T-029 m1-lived-as-been-no-dots (+1 more)

### Community 173 - "t024_shots_test.dart"
Cohesion: 0.11
Nodes (16): _globe, _green, main, pumpSheet, _simple, b, _home, _key (+8 more)

### Community 174 - "T-030 m1-sheet-drag"
Cohesion: 0.20
Nodes (9): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer), T-030 m1-sheet-drag (+1 more)

### Community 175 - "trip_marker.dart"
Cohesion: 0.22
Nodes (7): build, disc, heading, label, paint, shouldRepaint, TripMarker

### Community 176 - "Map"
Cohesion: 0.33
Nodes (4): byId, count, main, rows

### Community 177 - "PlaceStatus"
Cohesion: 0.33
Nodes (3): PlaceStatusConverter, UtcMsConverter, PlaceStatus

### Community 218 - "dart:async"
Cohesion: 0.29
Nodes (3): main, pct, raster

### Community 219 - "geo_fixtures.dart"
Cohesion: 0.29
Nodes (6): grid, lShape, lSites, rect, square, totalArea

### Community 221 - "green_tiles.dart"
Cohesion: 0.11
Nodes (17): base, _copy, ensureGreenTiles, f, greenStyle, greenTilesAsset, greenTilesBytes, greenTilesFile (+9 more)

### Community 222 - "t027_shots_test.dart"
Cohesion: 0.06
Nodes (30): fromList, parseWorldShapes, _ring, root, WorldShapes, _box, icons, _inCard (+22 more)

### Community 241 - "area_credit.dart"
Cohesion: 0.33
Nodes (3): areaCredit, areaCreditFrom, areaCreditText

### Community 242 - "area_codec.dart"
Cohesion: 0.14
Nodes (12): _area, AreaFormatException, areaFormatVersion, decodeAreas, encodeAreas, extra, fromList, json (+4 more)

### Community 243 - "country_search_page.dart"
Cohesion: 0.22
Nodes (8): build, CountrySearchPage, _CountrySearchPageState, createState, _pick, _picked, pushCountrySearch, _query

### Community 245 - "data_helpers.dart"
Cohesion: 0.20
Nodes (9): continents, db, fullFixture, jsonEncode, memDb, row, rows, smallFixture (+1 more)

### Community 246 - "dart:io"
Cohesion: 0.08
Nodes (15): CountriesRef, load, CountryCenter, parseCountryCenters, root, main, _asset, main (+7 more)

### Community 247 - "package:material_ui/material_ui.dart"
Cohesion: 0.12
Nodes (11): BackupBanner, build, entries, onNotNow, build, creditBody, CreditsSheetView, showCreditsSheet (+3 more)

### Community 251 - "Green map tiles (T-024)"
Cohesion: 0.33
Nodes (5): Device check, Green map tiles (T-024), Inputs, Steps, Tool versions

## Knowledge Gaps
- **1595 isolated node(s):** `countries50mAsset`, `countriesSourceId`, `countriesLayerId`, `countriesOpacity`, `null` (+1590 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 2461 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **124 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `stats_tab_view.dart` to `maplibre_probe.dart`, `country_sheet.dart`, `stats_tab.dart`, `map_tab_view.dart`, `list_row.dart`, `main.dart`, `pill_chip.dart`, `glass_sheet.dart`, `app_text_field.dart`, `schema_v1.dart`, `share_flow.dart`, `package:material_ui/material_ui.dart`, `gen_brn_voronoi.dart`, `press.dart`, `country_edit.dart`, `app_db.dart`, `share_page.dart`?**
  _High betweenness centrality (0.036) - this node is a cross-community bridge._
- **What connects `countries50mAsset`, `countriesSourceId`, `countriesLayerId` to the rest of the system?**
  _1595 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `T-025 m1-screens-restyle` be split into smaller, more focused modules?**
  _Cohesion score 0.14285714285714285 - nodes in this community are weakly interconnected._
- **Why does `AppDb` connect `guest_test.dart` to `t024_map_tab_test.dart`, `bootstrap.dart`, `settings_service.dart`, `drift_places_repository.dart`, `guest.dart`, `app_db.dart`?**
  _High betweenness centrality (0.009) - this node is a cross-community bridge._
- **Should `timeline_importer.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.12987012987012986 - nodes in this community are weakly interconnected._
- **Why does `PlaceStatus` connect `PlaceStatus` to `country_sheet.dart`, `share_card.dart`, `quick_pick_page.dart`, `country_edit.dart`, `app_db.dart`?**
  _High betweenness centrality (0.004) - this node is a cross-community bridge._
- **Should `timeline_test.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.14705882352941177 - nodes in this community are weakly interconnected._