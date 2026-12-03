# Graph Report - Been  (2026-12-03)

## Corpus Check
- 210 files · ~119,640 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 19 file(s) not represented in the graph (top: .xml 7, (none) 3, .ttf 3)

## Summary
- 2534 nodes · 3324 edges · 157 communities (126 shown, 31 thin omitted)
- Extraction: 99% EXTRACTED · 1% INFERRED · 0% AMBIGUOUS · INFERRED: 18 edges (avg confidence: 0.93)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `722d3770`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- shatter_transition.dart
- package:flutter/foundation.dart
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
- theme_controller.dart
- StatelessWidget
- common.mjs
- format_detector.dart
- analysis_options.yaml
- context7
- MainActivity.kt
- asd-ste100.md
- CustomPainter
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
- mapbox_route3d.dart
- m0_test.dart
- t020_shots_test.dart
- app_pressable.dart
- natural_edges_test.dart
- T-017 m0-maplibre-custom-style
- T-003 m0-map-provider-test
- MapLibre style (T-017)
- voronoi.dart
- schema_v1.dart
- SOURCES.md
- T-016 m0-own-drawn-map-spike
- T-009 m1-local-db-and-guest-mode
- area_codec.dart
- map_tab.dart
- Wayfinder
- area_ui_test.dart
- geo_assets_test.dart
- package:flutter_test/flutter_test.dart
- polygon_math.dart
- package:flutter_test/flutter_test.dart
- geo_types.dart
- tables.dart
- map_session.dart
- _
- T-010 m1-country-logging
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
- T-005 m0-3d-route
- ref_node_fs
- legacy_report.test.mjs
- package.json
- settings_tab.dart
- route3d_note_test.dart
- route3d_entry.dart
- geo_fixtures.dart
- drift_places_repository.dart
- places_repository.dart
- guest_test.dart
- guest.dart
- Table
- AreaMark
- dart:convert
- data_helpers.dart
- stats.dart
- design/design.dart
- stats_tab.dart
- app_ui_test.dart
- round_icon_button.dart
- map_tab_view.dart
- country_search_page.dart
- stats_tab_view.dart
- shell.dart
- State
- bootstrap.dart
- package:material_ui/material_ui.dart
- area_layer.dart
- settings_service.dart
- country_sheet_rules.dart
- theme_switch.dart
- T-021 m1-quick-pick-share-backup
- T-020 m1-search-stats-settings
- status_chip.dart
- screenshot-to-code (for the Designer)
- Exception
- settings_tab_view.dart
- String
- theme.dart
- country_search.dart
- db/app_db.dart
- MapSession

## God Nodes (most connected - your core abstractions)
1. `_` - 25 edges
2. `T-004 m0-areas-and-rough-shapes` - 22 edges
3. `T-010 m1-country-logging` - 21 edges
4. `T-005 m0-3d-route` - 19 edges
5. `T-009 m1-local-db-and-guest-mode` - 17 edges
6. `PROJECT_CONTEXT` - 16 edges
7. `main()` - 16 edges
8. `die()` - 16 edges
9. `PLAN.md: Travel & Summit Tracker (working title)` - 16 edges
10. `ringArea()` - 14 edges

## Surprising Connections (you probably didn't know these)
- `Fix round 2 (Builder, checked by the CEO, 2026-11-30)` --references--> `previousFor()`  [INFERRED]
  tickets/T-018-m1-legacy-area-ids.DONE.md → tool/geo/legacy_report.mjs
- `Review verdict (Reviewer)` --references--> `previousFor()`  [INFERRED]
  tickets/T-018-m1-legacy-area-ids.DONE.md → tool/geo/legacy_report.mjs
- `Plan (CEO, 2026-11-30; planner skipped: goal is clear; no phone needed)` --references--> `matchAreas()`  [INFERRED]
  tickets/T-018-m1-legacy-area-ids.DONE.md → tool/geo/legacy_ids.mjs
- `Fix round (Builder, checked by the CEO, 2026-11-30)` --references--> `buildLegacy()`  [INFERRED]
  tickets/T-018-m1-legacy-area-ids.DONE.md → tool/geo/legacy_report.mjs
- `Test report (Tester, 2026-11-30, no phone)` --references--> `recordSource()`  [INFERRED]
  tickets/T-018-m1-legacy-area-ids.DONE.md → tool/geo/common.mjs

## Import Cycles
- None detected.

## Communities (157 total, 31 thin omitted)

### Community 0 - "shatter_transition.dart"
Cohesion: 0.02
Nodes (71): a, abs, _base, box, build, buildShards, _c, capture (+63 more)

### Community 1 - "package:flutter/foundation.dart"
Cohesion: 0.20
Nodes (3): DesignDemoScreen, _gap, _section

### Community 2 - "geo_parse.dart"
Cohesion: 0.06
Nodes (25): AndroidTimelineParser, parse, activities, _degrees, _fromMs, _geoUri, lat, LatLng (+17 more)

### Community 3 - "colors.dart"
Cohesion: 0.04
Nodes (39): AppColors, background, brightness, contrastRatio, dark, error, focusRing, forBrightness (+31 more)

### Community 4 - "timeline_test.dart"
Cohesion: 0.14
Nodes (13): code, invalidJson, MalformedTimelineFile, message, TimelineImportException, toString, unreadable, UnsupportedTimelineFormat (+5 more)

### Community 5 - "pubspec.yaml"
Cohesion: 0.06
Nodes (30): dependencies, drift, drift_flutter, flutter, mapbox_maps_flutter, maplibre, material_ui, uuid (+22 more)

### Community 6 - "PLAN.md: Travel & Summit Tracker (working title)"
Cohesion: 0.09
Nodes (21): 0. How to use this file, 10. Data, 11. Privacy, safety and release rules, 12. Milestones, 13. Budget constraints, 14. What the planning agent should produce, 1. Product, 2. Plans and entitlements (+13 more)

### Community 7 - "status.dart"
Cohesion: 0.15
Nodes (10): all, color, dark, icon, light, of, pattern, StatusKind (+2 more)

### Community 8 - "models.dart"
Cohesion: 0.05
Nodes (33): clear, CountryEdit, details, iso3, _notes, _queue, _repo, _run (+25 more)

### Community 9 - "map_test_page.dart"
Cohesion: 0.05
Nodes (39): _advance, approximate, _areaControls, _areaIso, areas, areaStats, _areaStatus, _areaSub (+31 more)

### Community 10 - "Design (Designer)"
Cohesion: 0.11
Nodes (18): Acceptance criteria, Build notes (Builder), Colour tokens (hex; contrast computed by WCAG formula), Components, Demo screen layout (DesignDemoScreen, in AppScaffold, scrolls), Design (Designer), Developer sign-off, Goal (+10 more)

### Community 11 - "app_text_field.dart"
Cohesion: 0.11
Nodes (14): AppTextField, autofocus, build, controller, enabled, errorText, helperText, hintText (+6 more)

### Community 12 - "T-015 theme-switch-glass-shatter"
Cohesion: 0.14
Nodes (13): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Round 2 (Tester), Round 3 (glass) (Tester) (+5 more)

### Community 13 - "app_card.dart"
Cohesion: 0.15
Nodes (11): actionLabel, AppCard, body, build, empty, emptyIcon, emptyMessage, onAction (+3 more)

### Community 14 - "PROJECT_CONTEXT.md"
Cohesion: 0.12
Nodes (16): Changelog (latest 10 only), Conventions, Decisions (settled in grilling), Deferred Recommendations, Design references, Design system (T-002 spec in the ticket; approved 2026-11-29), External steps (developer does), Goal (+8 more)

### Community 15 - "You are The CEO"
Cohesion: 0.13
Nodes (14): Delegation mode, External steps (stop list), Keep tokens low, Lessons, MVP first, New chat per milestone, Phase 0: Intake and grilling, Phase 1: Per-ticket pipeline (+6 more)

### Community 17 - "T-001 toolchain-setup"
Cohesion: 0.18
Nodes (10): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Free accounts the developer must create (CEO never creates accounts), Goal, Plan (Planner), Review verdict (Reviewer) (+2 more)

### Community 18 - "T-006 m0-timeline-parsers"
Cohesion: 0.18
Nodes (10): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Failing tests (Tester, tests first), Goal, Plan (Planner), Review verdict (Reviewer) (+2 more)

### Community 19 - "app_button.dart"
Cohesion: 0.18
Nodes (10): AppButton, AppButtonVariant, autofocus, build, fullWidth, icon, label, loading (+2 more)

### Community 20 - "spacing.dart"
Cohesion: 0.20
Nodes (8): iconSize, maxContentWidth, minTapTarget, Radii, s4, screenPadding, sm, Space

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
Nodes (16): safeError, main, closeDb, deleteAll, done, host, main, meta (+8 more)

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
Cohesion: 0.06
Nodes (26): build, c, createState, DetailsCallback, dispose, horizontal, iso3, kind (+18 more)

### Community 34 - "UI craft"
Cohesion: 0.25
Nodes (7): 1. Process (do in order, never skip), 2. Motion budget (restraint is the rule), 3. GSAP, 4. Lenis smooth scroll (use sparingly), 5. React Bits (animated components), 6. Never, UI craft

### Community 35 - "area_clip_test.dart"
Cohesion: 0.10
Nodes (19): best, cases, _country, decodeAreas, dx, _edgeDist, _eps, files (+11 more)

### Community 36 - "main.dart"
Cohesion: 0.06
Nodes (20): AppScope, of, services, updateShouldNotify, AppServices, _Scope, _boot, build (+12 more)

### Community 38 - "StatelessWidget"
Cohesion: 0.13
Nodes (14): _StatusButton, _Group, _LinkRow, SettingsTabView, _SwitchRow, _CreditSheet, _ErrorBanner, _NoteChip (+6 more)

### Community 39 - "common.mjs"
Cohesion: 0.22
Nodes (20): Review verdict (Reviewer), areaId(), ASSETS, die(), download(), fnv1a(), HOSTS, parseJson() (+12 more)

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

### Community 46 - "fakes.dart"
Cohesion: 0.10
Nodes (20): build, calls, clear, dispose, disposed, err, error, failWith (+12 more)

### Community 60 - "natural_edges.dart"
Cohesion: 0.06
Nodes (31): canon, cells, countryArea, _displace, dx, eps, ex, flip (+23 more)

### Community 61 - "T-004 m0-areas-and-rough-shapes"
Cohesion: 0.09
Nodes (21): Acceptance criteria, Build notes (Builder), Build notes (Builder, Part A, change request: natural edges), Build notes (Builder, Part A, round 1), Build notes (Builder, Part A, round 2), Build notes Part B (Builder, 2026-11-30), Design (Designer), Design fix Part B (Designer, after device test) (+13 more)

### Community 62 - "mapbox_probe.dart"
Cohesion: 0.06
Nodes (28): _applyColors, _applyProjection, _brightness, build, dispose, _disposed, _error, focus (+20 more)

### Community 63 - "geo_types.dart"
Cohesion: 0.07
Nodes (25): approximate, Area, areas, AreaSet, _byId, extraPolygons, hashCode, holes (+17 more)

### Community 64 - "maplibre_probe.dart"
Cohesion: 0.03
Nodes (60): _addHatch, _apply, _applyColors, _approx, areas, attach, _b, _brightness (+52 more)

### Community 65 - "clip.dart"
Cohesion: 0.11
Nodes (18): clip, clipHalfPlane, clipRing, clipRings, cross, _cut, enters, _forEachEdge (+10 more)

### Community 66 - "country_layer.dart"
Cohesion: 0.07
Nodes (29): c, _clampGeometry, _clampRing, codes, _countries, countries50mAsset, countriesLayerId, countriesOpacity (+21 more)

### Community 67 - "mapbox_route3d.dart"
Cohesion: 0.03
Nodes (73): _applyTerrain, _brightness, buildMap, clearTileNote, _demId, dispose, _disposed, _emptyGeoJson (+65 more)

### Community 68 - "m0_test.dart"
Cohesion: 0.12
Nodes (11): build, calls, dispose, err, error, focus, main, onCountryTap (+3 more)

### Community 69 - "t020_shots_test.dart"
Cohesion: 0.10
Nodes (17): b, c, f, _font, _key, load, main, _opener (+9 more)

### Community 70 - "app_pressable.dart"
Cohesion: 0.13
Nodes (14): AppPressable, _AppPressableState, autofocus, border, build, child, createState, dimWhenDisabled (+6 more)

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

### Community 80 - "area_codec.dart"
Cohesion: 0.15
Nodes (11): _area, areaFormatVersion, decodeAreas, encodeAreas, extra, fromList, json, message (+3 more)

### Community 81 - "map_tab.dart"
Cohesion: 0.11
Nodes (12): build, createState, didChangeDependencies, dispose, MapTab, _MapTabState, _onError, _open (+4 more)

### Community 82 - "Wayfinder"
Cohesion: 0.15
Nodes (12): Decision tickets, Finish (hand off to the build pipeline), Fog of war, Mode 1: Chart the map, Mode 2: Work through the map, Out of scope, Plan, do not do, Refer by name (+4 more)

### Community 83 - "area_ui_test.dart"
Cohesion: 0.08
Nodes (21): AreaViewController, MapLibreAreas, a, _Areas, build, calls, dispose, error (+13 more)

### Community 84 - "geo_assets_test.dart"
Cohesion: 0.20
Nodes (8): _asset, best, _distance, j, main, _neCountry, ring, _sources

### Community 85 - "package:flutter_test/flutter_test.dart"
Cohesion: 0.12
Nodes (12): gz, main, sample, files, main, newest, withLegacy, main (+4 more)

### Community 86 - "polygon_math.dart"
Cohesion: 0.25
Nodes (6): inside, pointInPolygon, pointInRing, polygonArea, ringSignedArea, s

### Community 88 - "package:flutter_test/flutter_test.dart"
Cohesion: 0.12
Nodes (10): _check, main, main, main, b, buildLargeAndroid, i, main (+2 more)

### Community 89 - "geo_types.dart"
Cohesion: 0.29
Nodes (5): areaId, h, key, shapeAreaId, voronoiSiteId

### Community 90 - "tables.dart"
Cohesion: 0.07
Nodes (23): areaId, continent, countryId, countsByDefault, createdAt, deletedAt, dirty, fromSql (+15 more)

### Community 91 - "map_session.dart"
Cohesion: 0.09
Nodes (17): active, _attach, dispose, _disposed, _error, flat, focus, _forwardError (+9 more)

### Community 92 - "_"
Cohesion: 0.11
Nodes (13): _, app, c, drag, expectLater, expectTargets, fakeSearch, h (+5 more)

### Community 93 - "T-010 m1-country-logging"
Cohesion: 0.09
Nodes (21): Acceptance criteria, Build notes (Builder), Build notes (Builder, 2026-12-01), Design (Designer), Design (Designer, wrote UI code, 2026-12-01), Developer sign-off, Fix round 1 (Designer + Builder, 2026-12-01), Fix round 2 (Builder, after review round 1, 2026-12-02) (+13 more)

### Community 94 - "Map: <effort title>"
Cohesion: 0.29
Nodes (6): Decisions so far, Destination, Map: <effort title>, Not yet specified, Notes, Out of scope

### Community 95 - "route_data.dart"
Cohesion: 0.04
Nodes (47): a, _bad, bearing, clampReplayZoom, coords, cross, d, _deg (+39 more)

### Community 96 - "MapProbe"
Cohesion: 0.33
Nodes (6): MapProbe, MapboxProbe, MapLibreProbe, FakeProbe, _Probe, FakeProbe

### Community 98 - "route3d_page_test.dart"
Cohesion: 0.04
Nodes (43): MapboxRoute3d, buildMap, dispose, error, id, note, ready, replay (+35 more)

### Community 99 - "area_view_controller.dart"
Cohesion: 0.09
Nodes (16): approximate, AreaLoadStats, AreaTap, count, loadStats, name, onAreaTap, setAreaStatus (+8 more)

### Community 100 - "hatch_tile.dart"
Cohesion: 0.13
Nodes (13): build, buildHatchTile, endRecording, fill, _gap, HatchSwatch, hatchTileSize, p (+5 more)

### Community 102 - "route3d_page.dart"
Cohesion: 0.06
Nodes (31): build, _clear, color, controller, createState, dashed, _dismissed, dispose (+23 more)

### Community 103 - "package:material_ui/material_ui.dart"
Cohesion: 0.13
Nodes (11): ShatterTransition, ShatterTransitionState, brightness, ensureVisible, harness, main, pump, rawTap (+3 more)

### Community 104 - "frame_stats.dart"
Cohesion: 0.25
Nodes (5): count, FrameStats, over8, p99, _pct

### Community 105 - "legacy_report.mjs"
Cohesion: 0.27
Nodes (11): entry, { legacy_ids, report }, name, srcFile, loadPrevious(), prefixOf(), previousAssetAreas(), previousFor() (+3 more)

### Community 107 - "T-018 m1-legacy-area-ids"
Cohesion: 0.13
Nodes (20): Acceptance criteria, Build notes (Builder), Build notes (Builder, 2026-11-30), Design (Designer), Developer sign-off, Failing tests (Tester, tests first, 2026-11-30), Fix round 2 (Builder, checked by the CEO, 2026-11-30), Fix round (Builder, checked by the CEO, 2026-11-30) (+12 more)

### Community 108 - "area_credit.dart"
Cohesion: 0.33
Nodes (3): areaCredit, areaCreditFrom, areaCreditText

### Community 109 - "clip_adm2.mjs"
Cohesion: 0.14
Nodes (27): assetRe, bboxOf(), clipAndFill(), close(), hits(), iso, key(), loadDistricts() (+19 more)

### Community 110 - "T-005 m0-3d-route"
Cohesion: 0.10
Nodes (19): Acceptance criteria, Build notes (Builder), Build notes (Builder, 2026-11-30), Build notes round 2 (Builder, after device FAIL, 2026-11-30), Design (Designer), Design (Designer, wrote UI code, 2026-11-30), Design fix (Designer, 2026-11-30): async routes list, Design fix round 4 (Designer, 2026-12-01) (+11 more)

### Community 111 - "ref_node_fs"
Cohesion: 0.22
Nodes (3): steps, [platform, out = '.shots', name = 'screen'], [url, out = '.shots', name = 'page']

### Community 112 - "legacy_report.test.mjs"
Cohesion: 0.16
Nodes (4): area(), repoSrc, script, sq()

### Community 113 - "package.json"
Cohesion: 0.33
Nodes (6): polygon-clipping, description, devDependencies, polygon-clipping@^0.15.7, name, private

### Community 114 - "settings_tab.dart"
Cohesion: 0.12
Nodes (12): build, createState, _deleteAll, _deleting, didChangeDependencies, dispose, _setTerritories, SettingsTab (+4 more)

### Community 115 - "route3d_note_test.dart"
Cohesion: 0.33
Nodes (4): at, main, t0, tile

### Community 117 - "geo_fixtures.dart"
Cohesion: 0.29
Nodes (6): grid, lShape, lSites, rect, square, totalArea

### Community 118 - "drift_places_repository.dart"
Cohesion: 0.11
Nodes (18): _checkCountry, clear, clearArea, _counted, _db, deleteAll, dirtyAreaMarks, dirtyRows (+10 more)

### Community 119 - "places_repository.dart"
Cohesion: 0.11
Nodes (18): clear, clearArea, deleteAll, dirtyAreaMarks, dirtyRows, exportJson, list, markSynced (+10 more)

### Community 120 - "guest_test.dart"
Cohesion: 0.09
Nodes (17): DriftPlacesRepository, GuestService, PlacesRepository, FakeRepo, _FailRepo, db, fill, guest (+9 more)

### Community 121 - "guest.dart"
Cohesion: 0.20
Nodes (6): _db, dismissBackupPrompt, _get, guestId, _set, shouldPromptBackup

### Community 122 - "Table"
Cohesion: 0.24
Nodes (8): AreaMarks, Countries, Meta, Places, AreaMarks, Countries, Meta, Places

### Community 123 - "AreaMark"
Cohesion: 0.29
Nodes (8): AreaMark, AreaMarksCompanion, CountriesCompanion, Country, MetaCompanion, MetaEntry, Place, PlacesCompanion

### Community 124 - "dart:convert"
Cohesion: 0.08
Nodes (17): CountryCenter, parseCountryCenters, root, byId, count, main, rows, features (+9 more)

### Community 125 - "data_helpers.dart"
Cohesion: 0.20
Nodes (9): continents, db, fullFixture, jsonEncode, memDb, row, rows, smallFixture (+1 more)

### Community 126 - "stats.dart"
Cohesion: 0.22
Nodes (7): build, continents, countries, percent, Stats, StatsText, total

### Community 127 - "design/design.dart"
Cohesion: 0.12
Nodes (11): build, c, creditBody, CreditsSheetView, showCreditsSheet, t, fromPlace, kind (+3 more)

### Community 128 - "stats_tab.dart"
Cohesion: 0.14
Nodes (12): build, createState, didChangeDependencies, dispose, _error, _onError, _stats, StatsTab (+4 more)

### Community 129 - "app_ui_test.dart"
Cohesion: 0.12
Nodes (8): app, build, Counter, _CounterState, createState, main, n, small

### Community 130 - "round_icon_button.dart"
Cohesion: 0.14
Nodes (9): BootstrapErrorView, build, onRetry, build, floating, icon, label, onPressed (+1 more)

### Community 131 - "map_tab_view.dart"
Cohesion: 0.10
Nodes (17): banner, _BannerFor, _BannerForState, build, createState, _dismissed, error, globe (+9 more)

### Community 132 - "country_search_page.dart"
Cohesion: 0.17
Nodes (11): build, CountrySearchPage, _CountrySearchPageState, createState, hit, onTap, _pick, _picked (+3 more)

### Community 133 - "stats_tab_view.dart"
Cohesion: 0.15
Nodes (12): big, build, continents, countries, error, _Figure, includeTerritories, label (+4 more)

### Community 134 - "shell.dart"
Cohesion: 0.18
Nodes (9): build, createState, _index, initialIndex, mapTab, settingsTab, Shell, _ShellState (+1 more)

### Community 135 - "State"
Cohesion: 0.23
Nodes (10): CountrySheetView, _CountrySheetViewState, MapTabView, _MapTabViewState, ThemeSwitch, _ThemeSwitchState, MapTestPage, _MapTestPageState (+2 more)

### Community 136 - "bootstrap.dart"
Cohesion: 0.15
Nodes (9): bootstrap, centers, centersAsset, countriesAsset, countryNames, db, guest, repo (+1 more)

### Community 137 - "package:material_ui/material_ui.dart"
Cohesion: 0.22
Nodes (5): main, wrap, main, kinds, main

### Community 138 - "area_layer.dart"
Cohesion: 0.17
Nodes (10): areaAssets, _areaSets, areasToGeoJson, extraLandColor, extraLandFilter, features, iso3OfAreaId, jsonEncode (+2 more)

### Community 139 - "settings_service.dart"
Cohesion: 0.14
Nodes (10): async, _db, _get, _set, setIncludeTerritories, setQuickPickDone, setThemeMode, SettingsService (+2 more)

### Community 140 - "country_sheet_rules.dart"
Cohesion: 0.20
Nodes (9): bad, max, maxNotes, maxVisits, minYear, notesCounterAt, t, y (+1 more)

### Community 141 - "theme_switch.dart"
Cohesion: 0.18
Nodes (9): build, createState, _go, _items, _label, _pending, _select, _target (+1 more)

### Community 142 - "T-021 m1-quick-pick-share-backup"
Cohesion: 0.20
Nodes (9): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer), T-021 m1-quick-pick-share-backup (+1 more)

### Community 143 - "T-020 m1-search-stats-settings"
Cohesion: 0.20
Nodes (9): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer), T-020 m1-search-stats-settings (+1 more)

### Community 144 - "status_chip.dart"
Cohesion: 0.22
Nodes (6): build, label, onTap, selected, status, StatusChip

### Community 145 - "screenshot-to-code (for the Designer)"
Cohesion: 0.40
Nodes (4): Rules, screenshot-to-code (for the Designer), Steps, When to use it

### Community 147 - "settings_tab_view.dart"
Cohesion: 0.08
Nodes (21): build, c, children, confirmDeleteAll, deleting, false, _Header, icon (+13 more)

### Community 149 - "String"
Cohesion: 0.25
Nodes (6): AppScaffold, backLabel, body, build, title, String

### Community 150 - "theme.dart"
Cohesion: 0.25
Nodes (5): base, buildTheme, c, copyWith, textTheme

### Community 151 - "country_search.dart"
Cohesion: 0.33
Nodes (5): CountryHit, hits, q, rank, searchCountries

## Knowledge Gaps
- **1338 isolated node(s):** `countriesAsset`, `centersAsset`, `db`, `repo`, `guest` (+1333 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1935 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **31 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `stats_tab.dart`, `country_sheet.dart`, `maplibre_probe.dart`, `map_tab_view.dart`, `stats_tab_view.dart`, `route3d_page.dart`, `models.dart`, `map_test_page.dart`, `app_text_field.dart`, `schema_v1.dart`, `app_card.dart`, `gen_brn_voronoi.dart`, `app_db.dart`?**
  _High betweenness centrality (0.046) - this node is a cross-community bridge._
- **What connects `countriesAsset`, `centersAsset`, `db` to the rest of the system?**
  _1338 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `shatter_transition.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.024691358024691357 - nodes in this community are weakly interconnected._
- **Why does `AppDb` connect `settings_service.dart` to `bootstrap.dart`, `drift_places_repository.dart`, `guest_test.dart`, `guest.dart`, `app_db.dart`?**
  _High betweenness centrality (0.014) - this node is a cross-community bridge._
- **Should `geo_parse.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.06342780026990553 - nodes in this community are weakly interconnected._
- **Should `colors.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.04081632653061224 - nodes in this community are weakly interconnected._
- **Should `timeline_test.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.13725490196078433 - nodes in this community are weakly interconnected._