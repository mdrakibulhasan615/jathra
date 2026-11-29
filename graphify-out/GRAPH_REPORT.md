# Graph Report - Been  (2026-11-29)

## Corpus Check
- 79 files · ~26,655 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 16 file(s) not represented in the graph (top: .xml 7, (none) 3, .ttf 3)

## Summary
- 696 nodes · 740 edges · 60 communities (41 shown, 19 thin omitted)
- Extraction: 100% EXTRACTED · 0% INFERRED · 0% AMBIGUOUS
- Token cost: 0 input · 0 output

## Community Hubs (Navigation)
- shatter_transition.dart
- app_pressable.dart
- geo_parse.dart
- package:material_ui/material_ui.dart
- timeline_test.dart
- pubspec.yaml
- PLAN.md: Travel & Summit Tracker (working title)
- colors.dart
- models.dart
- typography.dart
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
- T-003 m0-map-provider-test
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
- check.mjs
- format_detector.dart
- analysis_options.yaml
- context7
- MainActivity.kt
- asd-ste100.md
- CustomPainter
- _Scope
- LESSONS.md
- README.md

## God Nodes (most connected - your core abstractions)
1. `PLAN.md: Travel & Summit Tracker (working title)` - 16 edges
2. `You are The CEO` - 10 edges
3. `T-001 toolchain-setup` - 10 edges
4. `T-006 m0-timeline-parsers` - 10 edges
5. `T-002 design-system` - 9 edges
6. `Design (Designer)` - 9 edges
7. `T-003 m0-map-provider-test` - 9 edges
8. `T-004 m0-areas-and-rough-shapes` - 9 edges
9. `T-005 m0-3d-route` - 9 edges
10. `T-007 m0-report-go-no-go` - 9 edges

## Surprising Connections (you probably didn't know these)
- `AndroidTimelineParser` --implements--> `TimelineParser`  [EXTRACTED]
  lib/timeline/android_parser.dart → lib/timeline/models.dart
- `IosTimelineParser` --implements--> `TimelineParser`  [EXTRACTED]
  lib/timeline/ios_parser.dart → lib/timeline/models.dart

## Import Cycles
- None detected.

## Communities (60 total, 19 thin omitted)

### Community 0 - "shatter_transition.dart"
Cohesion: 0.02
Nodes (71): a, abs, _base, box, build, buildShards, _c, capture (+63 more)

### Community 1 - "app_pressable.dart"
Cohesion: 0.05
Nodes (35): AppPressable, _AppPressableState, border, build, child, createState, dimWhenDisabled, _down (+27 more)

### Community 2 - "geo_parse.dart"
Cohesion: 0.06
Nodes (25): AndroidTimelineParser, parse, activities, _degrees, _fromMs, _geoUri, lat, LatLng (+17 more)

### Community 3 - "package:material_ui/material_ui.dart"
Cohesion: 0.06
Nodes (24): all, color, dark, icon, light, of, pattern, StatusPattern (+16 more)

### Community 4 - "timeline_test.dart"
Cohesion: 0.08
Nodes (19): code, invalidJson, MalformedTimelineFile, message, TimelineImportException, toString, unreadable, UnsupportedTimelineFormat (+11 more)

### Community 5 - "pubspec.yaml"
Cohesion: 0.09
Nodes (22): dependencies, flutter, material_ui, description, dev_dependencies, flutter_lints, flutter_test, environment (+14 more)

### Community 6 - "PLAN.md: Travel & Summit Tracker (working title)"
Cohesion: 0.09
Nodes (21): 0. How to use this file, 10. Data, 11. Privacy, safety and release rules, 12. Milestones, 13. Budget constraints, 14. What the planning agent should produce, 1. Product, 2. Plans and entitlements (+13 more)

### Community 7 - "colors.dart"
Cohesion: 0.10
Nodes (19): AppColors, background, brightness, contrastRatio, dark, error, focusRing, forBrightness (+11 more)

### Community 8 - "models.dart"
Cohesion: 0.10
Nodes (19): activities, Activity, end, endLat, endLng, lat, lng, parse (+11 more)

### Community 9 - "typography.dart"
Cohesion: 0.10
Nodes (17): base, enter, exit, fast, Motion, of, shatter, slow (+9 more)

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
Cohesion: 0.17
Nodes (11): Changelog (latest 10 only), Conventions, Decisions (settled in grilling), Deferred Recommendations, Design references, Design system (T-002 spec in the ticket; approved 2026-11-29), Goal, MVP (+3 more)

### Community 15 - "You are The CEO"
Cohesion: 0.18
Nodes (10): Delegation mode, Keep tokens low, Lessons, MVP first, Phase 0: Intake and grilling, Phase 1: Per-ticket pipeline, Rules, Subagents (+2 more)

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

### Community 21 - "T-003 m0-map-provider-test"
Cohesion: 0.20
Nodes (9): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer), T-003 m0-map-provider-test (+1 more)

### Community 22 - "T-004 m0-areas-and-rough-shapes"
Cohesion: 0.20
Nodes (9): Acceptance criteria, Build notes (Builder), Design (Designer), Developer sign-off, Goal, Plan (Planner), Review verdict (Reviewer), T-004 m0-areas-and-rough-shapes (+1 more)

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
Cohesion: 0.22
Nodes (6): build, label, onTap, selected, status, StatusKind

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
Cohesion: 0.29
Nodes (6): AppButton, AppCard, AppScaffold, AppTextField, StatusChip, DesignDemoScreen

### Community 40 - "format_detector.dart"
Cohesion: 0.40
Nodes (4): detect, isIosSegmentList, TimelineFormat, TimelineFormatDetector

### Community 41 - "analysis_options.yaml"
Cohesion: 0.50
Nodes (3): analyzer, exclude, include

### Community 42 - "context7"
Cohesion: 0.50
Nodes (3): npx, context7, @upstash/context7-mcp

## Knowledge Gaps
- **273 isolated node(s):** `npx`, `@upstash/context7-mcp`, `AppButtonVariant`, `label`, `onPressed` (+268 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 562 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **19 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `ShatterTransitionState` connect `app_pressable.dart` to `shatter_transition.dart`, `package:material_ui/material_ui.dart`?**
  _High betweenness centrality (0.007) - this node is a cross-community bridge._
- **What connects `npx`, `@upstash/context7-mcp`, `AppButtonVariant` to the rest of the system?**
  _273 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `shatter_transition.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.022988505747126436 - nodes in this community are weakly interconnected._
- **Should `app_pressable.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.04698581560283688 - nodes in this community are weakly interconnected._
- **Should `geo_parse.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.05975609756097561 - nodes in this community are weakly interconnected._
- **Should `package:material_ui/material_ui.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.06258890469416785 - nodes in this community are weakly interconnected._
- **Should `timeline_test.dart` be split into smaller, more focused modules?**
  _Cohesion score 0.082010582010582 - nodes in this community are weakly interconnected._