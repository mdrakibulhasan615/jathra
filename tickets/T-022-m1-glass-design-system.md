---
id: T-022
title: m1-glass-design-system
status: PLANNING
milestone: MVP
complexity: high
tdd: false
ui: true
designer_codes: true
external: []
depends_on: [T-021]
completed:
fix_loops: 0
---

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
- [ ] All components from SPEC.md exist in `lib/design/` with widget tests (48 dp, 200% text, labels, reduce-motion).
- [ ] Glass works over the MapLibre map on the S24+ with raster p90 ≤ 8 ms while panning; frosted fallback path tested.
- [ ] Tab highlight motion and staggered box entry match D-006; reduce-motion respected.
- [ ] No scroll flicker of the glass edge; overscroll keeps the glass background.
- [ ] Light theme, theme switch, ShatterTransition and Inter are gone; app builds; all tests pass; no test imports another `*_test.dart`.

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
## Test report (Tester)
## Review verdict (Reviewer)

## Developer sign-off
- [ ] Approved on:
