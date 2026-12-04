---
id: T-030
title: m1-sheet-drag
status: DONE
milestone: MVP
complexity: normal
tdd: false
ui: true
designer_codes: true
external: []
depends_on: [T-025]
completed: 2026-12-04
fix_loops: 1
---

✅ DONE 2026-12-04

# T-030 m1-sheet-drag

## Goal
Developer request (2026-12-04), country sheet (tap a country on the map):
1. Remove the close (X) button. Keep the grab bar (drag handle).
2. Drag zone: the grab bar and the top area of the sheet around it. The sheet follows the finger 1:1 while dragging down; dragging up also follows the finger, with rubber-band resistance (it cannot pass far above its rest place).
3. Release without close: the sheet snaps back to its rest place with the developer's motion rule (below).
4. Close by drag: released after a drag down past the threshold, or a downward fling, closes the sheet with a downward slide that continues the finger's speed. Threshold (CEO, from platform standards; Flutter BottomSheet closes at fling >= 700 dp/s or half the sheet height; the developer asked about 1/3 of the screen): close when the drag down >= min(1/3 of the screen height, 1/2 of the sheet height), or fling velocity down >= 700 dp/s. An upward fling cancels a close.
5. Close by map tap: a real tap (not a pan, not a pinch) on the visible map above the sheet closes it with a downward slide. Pans and pinches on the map do not close it. (Do not also select another country with that same tap.)
6. Android system Back still closes the sheet. TalkBack: the sheet keeps an accessible close action (a semantics "dismiss" / custom action on the sheet or grab bar), because the X is gone.

**Developer motion rule (D-006, SPEC §8):** ease in-out speed ("fade in, fade out": slow start, fast middle, slow end); a small jiggle (squash and stretch + follow-through, small overshoot) and a slight glass distortion while it moves; every animation can be interrupted (a new drag catches the sheet mid-motion); reduce motion = no movement, short fades only. Durations through `M.of(context, d)`. Animate transform and opacity only. Glass rules in PROJECT_CONTEXT (no RepaintBoundary/Opacity above Glass; glass reads its rect in paint; frosted body while moving).

## Acceptance criteria
- [x] No X on the country sheet; grab bar stays; 48 dp drag zone around it.
- [x] Drag down/up follows the finger (up with resistance); release below threshold snaps back with ease in-out + small overshoot jiggle + slight distortion.
- [x] Drag past threshold or fling down closes with a downward slide matching finger speed.
- [x] A real tap on the map above the sheet closes it downward; pans and pinches do not; the tap does not select another country.
- [x] System Back closes; TalkBack has a close action; reduce motion = no slide, short fade.
- [x] Mid-animation drag catches the sheet (interruptible).
- [x] Widget tests: drag below threshold snaps back; drag past threshold closes; fling closes; upward fling cancels; map tap closes; pan does not; Back closes; semantics dismiss action exists. Shots updated.
- [x] Device: smooth on the phone (no jank), glass stays correct while moving.

## Plan (Planner)
CEO plan (planner skipped; one component): the sheet is opened with `showGlassSheet` (T-025). Change that component (or the country sheet only, if other sheets must keep the X: check callers and decide; prefer the shared component so all sheets behave the same, but only remove the X where it exists on the country sheet unless other sheets have the same X). Use a drag controller over the sheet's slide animation; velocity from `DragEndDetails`; spring or curve for snap-back.
## Design (Designer)
UI code (2026-12-04): shared `GlassSheet` (glass_sheet.dart) gets `showClose` (default true) + a `drag` hook; all `showGlassSheet` sheets (country, Credits) have no X; Map style sheet (own route with dim) keeps its X. Drag zone = header (grab bar + title, 60 dp, full width); TalkBack dismiss action on the sheet node. country_sheet.dart `onMapTap`; map_tab.dart drops its own close-on-map-tap. New t030_sheet_drag_test.dart (10); t025 views/logic updated; shots t25_sheet(+_200) updated. analyze 0; 471 pass.
- Numbers (`SheetMotion`): close at drag >= min(1/3 screen, 1/2 sheet) or fling down >= 700 dp/s; upward fling >= 700 cancels. Snap back: spring stiffness 400, damping 0.72, ~4% overshoot, ~300 ms, keeps release speed. Drag close: starts at finger speed (min 800 dp/s), accel 5000 dp/s². Rubber band up max 32 dp (k 0.55); `DragStartBehavior.down`. Distortion: pill squash/stretch, max 2.5% at ~2000 dp/s, top anchored.
- Map tap: layer sees pointers without taking them (pans/pinches reach the map); tap = 1 finger, < touch slop, < 500 ms. The tap also reaches the screen below; MapTab drops the first map tap within 800 ms after a map-tap close (shortcut: a country tap right after an ocean close can be lost).
- Reduce motion: no slide/snap; 120 ms glass fade via `GlassAppear` (`AnimationBehavior.preserve`). A started close cannot be caught (route already popped).
- Open: should the Map style sheet lose its X too? Developer (2026-12-04): yes, same drag. Designer to apply (map_style_sheet.dart), then test + review. Agents paused by the usage limit (resets 20:10).
- Map style sheet (Designer, 2026-12-04): opens with `showGlassSheet` (no X, no dim), same SheetMotion; `MapStyleList` is the body; `MapStyleSheet` kept for standalone tests; `maxBodyHeight` removed. Bug fixed: Glass removed its Opacity at the end of a reduce-motion fade, which remounted the body (lost state, a row tap in the 120 ms fade failed). Fix in glass.dart: `Opacity` + `ImageFiltered` stay in the tree (`enabled: c < 1`); touches all glass components. Tests: map_style_sheet_test, t024_map_tab_test, glass_components_test updated; shots t24_sheet_* regenerated. analyze 0; 471 pass.
## Build notes (Builder)
Fix loop 1 (Designer, 2026-12-04): `showGlassSheet(passThroughTaps: false)` default = barrier that takes the tap and closes; only country + Map style sheets pass through. `showMapStyleSheet(onMapTap)` -> MapTab `_quietMapTap` 800 ms for both map sheets. `MapStyleSheet` removed (consts on `MapStyleList`). New tests: tap above Credits -> page button 0 taps; map tap closes Map style sheet and no country sheet opens. analyze 0; 473 pass. Note: a tap on map controls above a map sheet (chips, zoom) closes the sheet and also works the control (CEO: accepted, natural).
## Test report (Tester)
Device run 1 (2026-12-04, build BEFORE fix loop 1): country sheet PASS (no X, snap back, rubber band up, drag/fling close, map tap closes without opening a country, pan keeps sheet, Back); Credits PASS; Map style FAIL: map tap closes it and also opens that country (4/4) -> the item fix loop 1 fixed; recheck on the new build. Smooth: 0/124 frame gaps > 25 ms (SurfaceFlinger, debug). Shots `.shots/t30d_middrag_{down,up}-android.png`. Stats unchanged (10 of 197). Incident: a Back left the app; taps landed in Developer options (dialog opened + cancelled, nothing changed, USB debugging on). Not tested: TalkBack, reduce motion, mid-animation catch, release timing.
Device run 2 (2026-12-04, new build): PASS. Map style: 5 country taps above it close it, no country opens; country sheet: 3 taps close it, no other country opens; Credits: taps above close it, no Licences, toggle unchanged. Foreground checked before each tap. Stats unchanged.
## Review verdict (Reviewer)
Review 1 (2026-12-04): NEEDS_FIXES.
- [Designer] glass_sheet.dart:217-221, 391-424: the pass-through `_TapCatcher` applies to every sheet; a tap above the Credits sheet closes it AND reaches the Settings row below (can flip a toggle). Fix: pass-through opt-in for the map sheets only (country, Map style); other sheets keep a barrier that takes the tap and closes. Test: tap above Credits does not reach the page.
- [Builder] map_tab.dart:129-131 + map_style_sheet.dart:214: Map style sheet passes map taps through but does not set `_quietUntil`; a country tap closes it and opens that country's sheet. Fix: pass the 800 ms quiet callback from `showMapStyleSheet` to `onOutsideTap`. Add a MapTab test.
Review 2 (2026-12-04): PASS. Default barrier = dismissible colourless ModalBarrier; only country_sheet.dart:32 and map_style_sheet.dart:201 pass through; `_quietMapTap` (map_tab.dart:110) used by both map sheets; no MapStyleSheet refs left; both new tests fail without the fixes. analyze 0; 473 pass. Open: device run, raster cost of the always-present Opacity.
- (Review 1) OK: gestures, thresholds, spring, exit timing, double-pop guards, Back, TalkBack, reduce motion, disposal; 800 ms shortcut accepted; glass.dart Opacity inside the filter is within the glass rule (one OpacityLayer per GlassAppear at alpha 255: check cost on the phone). Not blocking: `MapStyleSheet` now test-only (dead in the app).

## Developer sign-off
- [x] Approved on: 2026-12-04
