---
id: T-022
title: m1-glass-design-system
status: DONE
milestone: MVP
complexity: high
tdd: false
ui: true
designer_codes: true
external: []
depends_on: [T-021]
completed: 2026-12-03
fix_loops: 1
---
✅ DONE 2026-12-03

# T-022 m1-glass-design-system

## Goal
Replace the T-002 design system with the dark liquid-glass system (D20, map `wayfinder/glass-redesign/MAP.md`, spec `wayfinder/glass-redesign/SPEC.md`). Port from the git-ignored prototypes `wayfinder/glass-redesign/proto/system/` and `proto/glass/` (shader `glass.frag`, `glass.dart`, `tokens.dart`, `components.dart`).
- Tokens: palette, status colours (Been #6CC0F0, Lived #3DD6A3, Wishlist #F2A93B, danger #FF7A6B), ink levels, glass levels, radii + `concentricRadius`, spacing, line widths, Outfit 200-500 type scale with capped scale for large numerals.
- Glass: own shader in `BackdropFilter(ImageFilter.shader)` + `BackdropGroup`; position read at paint time; frosted fallback when `ImageFilter.isShaderFilterSupported` is false. Add a subtle colour fringe on the edge while the backdrop moves (reference `wayfinder/glass-redesign/ref-edge-colour-distortion.jpg`).
- Icons: Phosphor Light TTF (MIT) bundled with own IconData constants (phosphor_flutter does not compile on Flutter 3.50). Icons scale with text.
- Components: glass card + ↗ button, pill chip (full, compact), primary/secondary/destructive buttons, round map button, zoom capsule, bottom pill (3 tabs), sheet, dialog (Cancel first, first focus), toggle, list row, numeral block, banner, status dot, TripMarker (M5, dashed ring).
- Motion (D-006): tab highlight moves with fade, slight jiggle (squash/stretch + follow-through) and slight glass distortion, interruptible; glass boxes enter staggered (fade + slight rise + blur-to-sharp, box before content, ~200-350 ms, ~60-100 ms stagger, small overshoot); reduce-motion = no movement, short fades.
- Fix the prototype bugs: glass edge light flickers while scrolling on Stats; overscroll shows a black background instead of glass.
- Delete: light theme, ThemeSwitch, ShatterTransition (T-015), Inter font and their tests. Tag first (`pre-glass-theme-removal`).
- Move shared test helpers into helper files with no `main` (T-021 CEO_RECOMMENDATION, LESSONS).
- Existing screens keep working on the new tokens (full restyle is T-023/T-025).

## Acceptance criteria
- [x] All components from SPEC.md exist in `lib/design/` with widget tests (48 dp, 200% text, labels, reduce-motion).
- [x] Glass works over the MapLibre map on the S24+ with raster p90 ≤ 8 ms while panning; frosted fallback path tested.
- [x] Tab highlight motion and staggered box entry match D-006; reduce-motion respected.
- [x] No scroll flicker of the glass edge; overscroll keeps the glass background.
- [x] Light theme, theme switch, ShatterTransition and Inter are gone; app builds; all tests pass; no test imports another `*_test.dart`.

## Plan (Planner)
Brief 2026-12-03 (Planner). Deletions are safe: only `design_demo_screen.dart` imports map_test_page, m0_probes, frame_stats, route3d/. KEEP `map_probe.dart` and the live map files.

**Designer adds**
- `lib/design/tokens/glass_tokens.dart` (from proto `tokens.dart`; rename C→Palette, S→Gap, R→Corners, M→Motion (merge `Motion.of`), T→TextStyles, Ic→IconSize; keep `Ph`, `concentricRadius`).
- `lib/design/glass/glass.dart`, `shaders/glass.frag`.
- `lib/design/components/`: press, glass_card (+CornerArrow), pill_chip, round_map_button, zoom_capsule, bottom_pill, glass_sheet, glass_dialog, glass_toggle, list_row, numeral_block, glass_banner, status_dot, trip_marker (+DashedRing), glass_entrance.
**Designer changes**
- `app_button.dart` restyle, same API. `theme.dart`: dark only, Outfit.
- `colors.dart`, `status.dart`, `typography.dart`, `spacing.dart`: compatibility layer to new values, `b` ignored, comment `shortcut: dark only, T-023/T-025 remove this layer`. app_card, app_scaffold, app_text_field, status_chip restyle via tokens.
**Builder**
- `main.dart`: `loadGlass()` before runApp; remove ThemeController, ShatterTransition, darkTheme, themeMode; always `SystemUiOverlayStyle.light`; app-wide `scrollBehavior` (overscroll false, clamping); licences Outfit OFL + Phosphor MIT.
- `settings_service.dart`: remove themeMode/setThemeMode (stale row harmless). `settings_tab_view.dart`: remove ThemeSwitch row and Debug button. `design.dart` exports.
- Delete: theme_switch, shatter_transition, theme_controller, `lib/design/demo/`, `lib/m0/{map_test_page,m0_probes,frame_stats}.dart`, `lib/m0/route3d/`, `fonts/Inter-*.ttf`, Inter `fonts/OFL.txt`, `assets/m0/routes_demo.json`.
- No change: light map style and `Brightness` params in map code (dead path; T-023 removes).

**Steps**
1. Tag `pre-glass-theme-removal` (after the commit choice).
2. Builder: move shared test helpers; tests green.
3. Builder: pubspec, deletions, main/settings wiring, old tests; analyze + test green.
4. Designer: tokens → glass shader + fallback → components → motion.
5. Designer: fix the two proto bugs (root cause first).
6. Tester: widget tests, then S24+ checks (raster p90, 200%, reduce-motion, scroll, overscroll).

**pubspec**: remove Inter; add Outfit 200-500 + `fonts/Outfit-OFL.txt`; PhosphorLight `fonts/Phosphor-Light.ttf` + `fonts/Phosphor-LICENSE.txt` (MIT); `shaders: [shaders/glass.frag]`; remove routes_demo.json. No new packages.

**Interfaces**
- `Future<void> loadGlass()` (catch: `safeError`, frosted). `ui.FragmentProgram? glassProgram` (null = frosted, tests do not crash). `ValueNotifier<bool> forceFrosted` (test seam).
- `Glass({required double radius, GlassLevel level = GlassLevel.base, required Widget child})`.
- `GlassEntrance({required int index, required Widget child})`: delay index×80 ms, 280 ms fade + rise, `Curves.easeOutBack`; box first, then content; blur-to-sharp on content only, never an ancestor of `Glass`.
- `BottomPill`: underdamped `SpringSimulation` via `animateWith` (retarget from current velocity); x-scale by velocity (max ~1.08). Reduce-motion: 120 ms cross-fade only.

**Risks**
- Black overscroll: probable cause `StretchingOverscrollIndicator` offscreen layer → empty backdrop. Fix: scrollBehavior overscroll false + clamping. Test: no StretchingOverscrollIndicator under Stats; device shot at scroll end.
- Edge flicker: cause unknown; find on device, write in build notes. Check (a) sub-pixel `uRect` → snap to physical pixels, (b) off-screen card hits `tap()` clamp, (c) 60 vs 120 Hz. Test: 5 s scroll recording.
- Colour fringe: static per-channel bend (1.10/0.90), tuned subtle; shows on backdrop edges, so reads as motion. No velocity code.
- Fallback: test `forceFrosted = true` and `glassProgram = null`.
- 200% text: each component at `TextScaler.linear(2)`, 360 dp, no overflow; numerals and pill labels cap 1.3x.
- Reduce-motion: `disableAnimations: true` → no transform. Perf: raster p90 ≤ 8 ms over MapLibre pan (proto 5.9-6.7 ms).

**Tests**
- `test/app/helpers.dart` (no main): closeDb, host, meta, setMeta, services, settle (t020_logic); app, fakeSearch, small, expectTargets (t020_views); sampleText, quickPick, mapWithBanner (t021_views). Repoint 7 cross imports (t020_shots, t021_extra ×3, t021_logic, t021_main_wiring, t021_shots ×2, t021_views).
- New: `test/design/glass_components_test.dart` (48 dp, 200%, semantics, reduce-motion), `test/design/glass_tokens_test.dart` (SPEC §1 contrast, concentricRadius, Outfit theme).
- Delete: theme_switch_test, demo_test, tokens_theme_test, route3d_page_test, route3d_note_test, route_data_test, MapTestPage/FrameStats tests in m0_test and area_ui_test (keep statusColor and hatch tile tests).
- Update: components_test; theme tests in t020_views (190, 231), t020_logic (268-300), t021_main_wiring (94-105) → one test "app is dark, Settings has no theme row"; themeMode calls in map_logic_test (194, 205); ThemeController params in shots/views; Inter font loads → Outfit + PhosphorLight.
- Grep: no `import '.*_test.dart'` in `test/`. No `ThemeMode`, `ShatterTransition`, `Inter` in `lib/`. Analyze 0 issues.

**Notes**: route3d deletion removes `route_data.dart` (T-005 deferred `legLine` fix): restore from the tag in M5. Planner did not read proto `components.dart` body; flicker and overscroll causes are hypotheses for the device check.
## Design (Designer)
## Build notes (Builder)
Part 1 (Builder, Opus, 2026-12-03): steps 2-3 done. 1 new, 18 changed, 20 deleted (staged `git rm`, no commit). Analyze 0 issues; tests 324 pass, 20 skipped; shot tests (SHOTS=true) 23 pass.
- `test/app/helpers.dart` (no main): plan helpers + `sampleSections`, `sampleExisting`, `testNames`, `loadAppFont`. All 7 cross imports repointed; grep finds no `import '*_test.dart'`.
- Deleted: theme_switch, shatter_transition, theme_controller, `lib/design/demo/`, `lib/m0/{map_test_page,m0_probes,frame_stats}.dart`, `lib/m0/route3d/` (5), Inter TTFs (3), `fonts/OFL.txt`, `assets/m0/routes_demo.json`; tests theme_switch, demo, tokens_theme, route3d_page, route3d_note, route_data.
- `main.dart`: dark only (`buildTheme(Brightness.dark)`), `SystemUiOverlayStyle.light`, `scrollBehavior` overscroll false + clamping. No font licence registered now.
- settings_service: themeMode removed. settings_tab_view: Appearance header, theme row, Debug block removed. design.dart: 4 exports removed. pubspec: Inter, OFL.txt, routes_demo removed.
- Tests: host/app helpers dark, no theme param; theme test → "MainApp: app is dark, Settings has no theme row"; m0_test keeps statusColor tests; area_ui_test keeps hatch tile test; duplicate dark shots removed; shot names lost "_light".
- Deviation: dropping Inter font loads broke 9 tests (test font wider → share legend overflow, Retry off-screen). Added `loadAppFont()` (Roboto from Flutter cache under `AppType.family`, `shortcut:` comment). Designer must switch it to bundled Outfit.
- Open for Designer: `typography.dart` still `family = 'Inter'` (system fallback now); components_test update; Outfit/Phosphor fonts + licences; shader + `loadGlass`; StretchingOverscrollIndicator test.
Part 2 (Designer, 2026-12-03): steps 4-5 done. Analyze 0; tests 341 pass, 24 skipped (17 new design tests); shots 23 pass. No commit.
- New: `lib/design/tokens/glass_tokens.dart` (Palette, Gap, Corners, Line, Motion, TextStyles, IconSize, Ph, concentricRadius); `lib/design/glass/glass.dart`; `shaders/glass.frag`; components press, glass_card (+CornerArrow), pill_chip, round_map_button, zoom_capsule, bottom_pill, glass_sheet, glass_dialog (+showGlassDialog), glass_toggle, list_row, numeral_block, glass_banner, status_dot, trip_marker (+DashedRing), glass_entrance. Fonts Outfit 200-500 + OFL, Phosphor-Light + MIT licence. Tests glass_tokens (5), glass_components (12), t022_shots (4, SHOTS only).
- Changed: pubspec (shaders, fonts, licence assets); main.dart (LicenseRegistry, `await loadGlass()`); theme.dart dark only Outfit (`buildTheme([ignored])`); compatibility layer colors/status/typography/motion/spacing (`shortcut: dark only, T-023/T-025 remove this layer`); AppButton 52 dp pill, same API, loading label for TalkBack; AppCard opaque bgRaised + rim (not glass: stale rect in old ListViews; T-025); AppScaffold, AppTextField, StatusChip on tokens; helpers `loadAppFont()` loads Outfit + PhosphorLight.
- Glass: nullable `glassProgram` (null = frosted); `forceFrosted` seam; uniforms `uFringe` 0.16, `uAppear`; edge coverage blend.
- Motion: BottomPill spring stiffness 320, damping 0.62 (~8% overshoot, ~400 ms), retargets from velocity; x-stretch ≤1.08 + y-squash, highlight ≥65% opacity while moving; reduce-motion 120 ms cross-fade. GlassEntrance index×80 ms, rise 12 dp easeOutBack 280 ms, content +80 ms blur 4→0; fade inside Glass (`GlassAppear`→`uAppear`).
- Root cause black overscroll (S24+): Impeller `StretchEffect` wraps content in `ImageFiltered` offscreen layer → empty backdrop. Fix overscroll off + clamping; test guards it.
- Root cause edge flicker (S24+): DPR 2.625 → sub-pixel glass during drag; anti-aliased ClipRRect cut the 1-2 px rim differently each frame (rim 146→113→80→59). Fix: shader snaps rect, draws own edge, plain clip 2 dp larger. 10/10 frames same rim.
- Rules: never Opacity, ImageFiltered or stretch above a Glass; no per-item RepaintBoundary behind Glass.
- Not done: raster p90 (Tester), TalkBack (developer), shader distortion during tab move (squash/stretch is the distortion), `showGlassSheet` helper. Shader path has no automated test (flutter test lacks shader filters).
- Open: dialog button order. Ticket/PLAN_OVERVIEW "Cancel first" vs SPEC §6 "destructive first, cancel last". Component lets the caller set order; Cancel gets autofocus. Developer to decide.
- Shots: `.shots/t22_controls*.png`, `t22_surfaces*.png` (frosted, 100% + 200%); device `t22_dev_*.png`.

## Test report (Tester)
2026-12-03: PASS. Analyze 0; tests 344 pass, 24 skipped (+3 new); shots 23 pass; `flutter build apk --profile` passes. Greps clean (no cross test imports; no ThemeMode/ShatterTransition/ThemeSwitch/ThemeController/'Inter' in lib).
- Raster p90 6.2-6.4 ms (p99 6.9-7.5 ms, ~290 frames / 5 s) while MapLibre pans under GlassCard, 2 RoundMapButtons, ZoomCapsule, BottomPill; shader path (frosted=false); profile build S24+; `addTimingsCallback` (T-003 method), 24 adb swipes. Frame times exclude native map render cost.
- Device: scroll of glass cards over the map: no edge flicker (rim p50 94 over 16 frames, slow + fast); scroll end shows the map, not black. Reduce-motion: highlight jumps, no stretch; animation scales restored to 1.0.
- New `test/design/t022_reduce_motion_test.dart` (3): Press/PillChip/GlassToggle reduce-motion; dialog Back = null, Cancel first focus.
- New harness `test/device/t022_glass_bench_main.dart` (not a unit test): `flutter build apk --profile -t test/device/t022_glass_bench_main.dart --dart-define-from-file=env.local.json`, `adb install -r`, read `T22BENCH` in logcat. `NOGLASS=true` baseline not run.
- Shots `.shots/t22_test_*.png`.
- Not tested: real app Stats on device (quick pick first; Skip would write user data); TalkBack (developer); 200% on device (widget tests + shots cover); colour fringe by eye; shader path automated test (not possible in flutter test). Flicker from 16 shots, not every frame.
- Real app uses no glass on screens yet (T-023/T-025).
## Review verdict (Reviewer)
Review 1 (2026-12-03): NEEDS_FIXES.
- [designer] `glass_dialog.dart:47`: `showGlassDialog` uses `showDialog`; `DialogRoute.buildTransitions` puts a 150 ms `FadeTransition` above the dialog Glass (empty backdrop while fading, same cause as black overscroll), and ignores reduce-motion. Fix: `showGeneralDialog` with transform-only transition (or fade via `GlassAppear`); duration 0 with reduce-motion; test: no FadeTransition/Opacity ancestor of the dialog Glass.
- [designer] `trip_marker.dart:33`: heading sign wrong (Phosphor navigation arrow points NW). Fix: `angle: heading + math.pi / 4`, fix comment; test: heading 0 → rotation +pi/4.
- Passed: glass fallback and `safeError`; motion disposal and spring retarget; accessibility; deletions; licences; no cross test imports; bench harness not run by `flutter test`, prints no token.
- Not blocking: 8 unused `Ph` constants (for T-023). Reviewer view on dialog order: SPEC §6 (destructive first, Cancel last, autofocus Cancel).
- Fix loop 1 (Designer): `showGlassDialog` → `showGeneralDialog`, 200 ms scale 0.96→1 (`Motion.ease`, transform only), glass fades via `GlassAppear`; reduce-motion duration 0, no transform; Back = null; Cancel autofocus kept. TripMarker `heading + math.pi / 4`. +3 tests in `t022_reduce_motion_test.dart`. Analyze 0; tests 347 pass, 24 skipped. Shots t22_controls*.png regenerated (arrow correct). Not on device; close uses the same 200 ms.

Review 2 (2026-12-03): PASS, no blocking. `showGeneralDialog` own transitionBuilder (no default fade); GlassAppear fades inside the shader; reduce-motion 0 ms open and close, no Transform; barrier, Back = null, Cancel focus kept; arrow NNE at 0.6 rad (correct). New tests fail if either bug returns. No close-phase test (same builder, low risk). CEO gate run: analyze 0; tests 347 pass, 24 skipped.

## Developer sign-off
- [x] Approved on: 2026-12-03 (developer: "Approve T-022"). Dialog button order still open.
