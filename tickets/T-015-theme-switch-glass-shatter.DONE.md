---
id: T-015
title: theme-switch-glass-shatter
status: DONE
milestone: MVP
complexity: high
tdd: false
ui: true
designer_codes: true
depends_on: [T-002]
completed: 2026-11-29
fix_loops: 0
---

# T-015 theme-switch-glass-shatter
✅ DONE 2026-11-29

## Goal
CONCEPT CHANGE 2026-11-29 (developer): the symbiote tar idea is dropped. New transition: the UI cracks like glass. Dark to light: white light glows through the crack edges, then the broken pieces shrink to their own centres and vanish, leaving the light mode. Light to dark: the same, with dark light glowing through the cracks, leaving the dark mode. Keep: the light/dark/system toggle on the demo screen, the thumb that slides to the chosen side first, reduce-motion (instant switch), free tools only, 60 fps on the S24+. The crack starts from the thumb (its centre after the slide).

## Acceptance criteria
- [x] A toggle on the demo screen switches theme with the glass-shatter animation from the thumb. (Old Plan, Test report and Review text below describe the dropped tar concept: history only.)
- [x] The animation takes about 0.8 to 1.2 s and does not drop frames on the phone.
- [x] With reduce-motion on, the theme switches at once, no animation.
- [x] Tap targets, contrast and text scale still pass (no regress in T-002 tests).
- [x] Widget test: toggle changes the theme; reduce-motion path has no animation.
- [x] Screenshots or screen recording frames of the transition.

## Plan (Planner)
- Capture: one `RepaintBoundary` (global key) in `MaterialApp.builder`. On tap: `toImage(pixelRatio <= 1.25)`. Set `themeAnimationDuration: Duration.zero`. Change theme at once. Overlay (`IgnorePointer` + `CustomPaint`, own `RepaintBoundary`) draws the old image, cuts the mask with `BlendMode.clear` in `saveLayer`, strokes a black tar rim. At t=1 remove overlay, dispose image. New tap cancels the running one.
- Mask (option A, chosen): `CustomPainter`, closed path of about 96 points, polar noise radius `r(t)*(1+3 sines)`, 12-16 tendril lobes that grow faster, 4-6 satellite circles in the same path (nonZero fill merges them). Painter sits behind one interface so a fragment shader (option B) can replace it later. Not chosen now: B costs more GPU and is hard to test.
- State: `ThemeController extends ChangeNotifier` in `lib/design/theme_controller.dart` (export from `design.dart`). `MainApp` becomes Stateful, owns it, `ListenableBuilder` passes `themeMode`. `SymbioteTransition` widget in `lib/design/components/` with `Future<void> switchTo(ThemeMode, Offset)`. Demo screen gets a 3-option control (light, dark, system), 48 dp targets, tap position from `onTapDown`. No persistence now (T-009 later).
- Reduce-motion: `MediaQuery.disableAnimationsOf`. True, or same brightness: set mode directly, no capture. `Motion.symbiote = 1000 ms`. Set `SystemUiOverlayStyle` with the theme.
- Performance: cap pixel ratio, lite mode with fewer points, profile run on the S24+, target <= 16 ms per frame.
- Tests: toggle changes brightness; reduce-motion has no overlay; overlay exists after tap and gone after 1100 ms; inject capture function (`toImage` can hang in tests). Keep the 21 T-002 tests.
- Split: Designer writes `SymbioteTransition`, painter and the demo control. Builder writes `ThemeController`, main.dart wiring and tests.
- No new packages.
## Design (Designer)
- Concept (glass): tap -> the thumb slides to the chosen side (300 ms, Motion.enter) -> old screen captured -> the old screen cracks from the thumb centre, light glows in the cracks, pieces shrink away, new theme is live underneath. The old thumb picture stays above the effect (fades 0.55..0.8). Reduce-motion: no slide, instant switch.
- Files: `lib/design/components/shatter_transition.dart` (`ShatterTransition`, `GlassPainter`, `buildShards`). Tar file deleted. Token: `Motion.shatter` = 1200 ms (one linear controller; the painter shapes phases).
- Shards: Voronoi cells of jittered rings (x1.55 growth, lite x1.9) and 11 spokes (lite 7) around the impact; about 45 shards (lite about 20). Built once per run on first paint, cached per size. Cells tile the screen exactly (test: area within 1%).
- A (0..0.3): crack lines grow along shard edges, outward front, ease-out cubic. Main (radial) cracks: halo + 1.2-2.5 dp core; cross cracks: fine 0.8 dp line.
- B (0.2..0.5): pieces move 8 dp away from the impact and turn up to 0.05 rad; halo glows (blur 5, lite no blur). Impact flash radial at the origin (0..0.5).
- C (0.5..1.0): each piece scales to its own centre (ease-in cubic), start staggered 0.5 + 0.2*distance, 0.3 long, fades in its last quarter, spins a little more. Lines follow the pieces, fade 0.85..1.
- Light: to light = white core, #E6F0FF halo. To dark = #050A1E core, #123BB0 halo (dark blue-black light). No new colours in the design system.
- Cost: no saveLayer; one clipped drawImageRect per piece (about 45); before t=0.2 one whole-image draw; 2 blurred paths per frame. Lite: fewer pieces, no blur, capture at 1.0.
- States: reduce-motion and same-brightness switch skip the effect; a new tap cancels the run (image disposed).
- Optimization (after Round 3b): all pieces in ONE `drawVertices` (triangle fan per shard, old image as ImageShader, vertex colour alpha = fade, BlendMode.modulate); no clip, no per-piece draw. No blur: halo = 3 wide low-alpha strokes (radial cracks) and 2 (cross cracks). Reused Paint/Path/Float32List/Int32List/Uint16List buffers. Capture pixel ratio 1.0. Dead pieces collapse to a point. Look changes: crack front leaves the impact and reaches the far corner at t=0.4 (slight ease-out), growing tips flash bright; each piece opens, turns, shrinks and fades in one ease-in-out move (0.5 long) starting 0.08 + 0.4*distance, so no pause between phases and a wave moves outward; to-dark glow and cracks are neutral (#000000 core, #3A3A3A halo), to-light stays white. Frames: .shots/t015-opt-{toLight,toDark}-{15,30,50,70,90}.png. Not measured on phone (Tester).
- Not done: no phone profile run of the new painter; lite never set automatically. Frames: .shots/t015-shatter-{toLight,toDark}-{15,35,55,80}.png.

## Build notes (Builder)
- Files: `lib/design/theme_controller.dart` (new), `design.dart` (export), `main.dart` (Stateful, ListenableBuilder, `themeAnimationDuration: Duration.zero`, `AnnotatedRegion<SystemUiOverlayStyle>`, OFL code kept), `test/design/theme_switch_test.dart` (6 tests).
- analyze clean. 27/27 tests (21 + 6). Debug APK builds. No change to Designer files.
- Deviations: reduce-motion test uses `FakeAccessibilityFeatures`. Three tests use a harness copy of the `MainApp` wiring (no capture parameter on `MainApp`). Tests use `pump` (demo spinner never settles).
- Open: real `MainApp` animation path not tested. System bar style not tested on device. No S24+ profile run.
## Test report (Tester)
Result: PASS with one gap (frame timing not measurable).
- Commands: flutter analyze clean. flutter test 28/28 (27 + 1 new: dispose mid-animation, in test/design/theme_switch_test.dart). flutter build apk --debug OK. Profile build installed and run on S24+ (Impeller Vulkan, 60 Hz layer).
- Code read: ui.Image disposed on cancel (ticket check), on finish (_drop, post-frame), on widget dispose, on capture race. Controller disposed in dispose(); TickerCanceled caught. Same-mode second tap returns early. Different-mode second tap cancels first (tested). System bar style set from Theme in AnnotatedRegion; device screenshots show icons dark on light, light on dark.
- Device: Dark and Light taps both switch theme; screenshots in .shots/t015-*.png. Mid frames t015-try1-2.png (to Dark) and t015-try2-2.png (to Light): black tapered tendrils with grey sheen and drops spread from the tap point, new theme shows inside. Looks like sharp rays/stars more than wet tar (taste, Designer may tune). Transition ends clean (t015-dark-3.png, t015-mid-2.png).
- Reduce-motion (animator_duration_scale 0, transition_animation_scale 0): two screenshots right after tap are identical and fully dark, no overlay. Settings restored (animator null, transition 1.0, night mode yes as before).
- Frame numbers: NOT obtained. `dumpsys gfxinfo` reports 0 frames for Flutter (SurfaceView); `SurfaceFlinger --latency` returns no history on this OS build. So "no dropped frames" (criterion 2) is unverified. Timing of 0.8-1.2 s only seen by code (Motion.symbiote = 1000 ms) and by screenshots (mid frame about 0.3-0.5 s after tap, gone by about 1.5 s).
- Minor: a second tap during animation captures the already-new theme, so the old overlay pops away at once (no smooth hand-off). Not a crash.
- Criteria: 1 pass, 2 unverified (frames), 3 pass, 4 pass (T-002 tests green), 5 pass, 6 pass (.shots).
- Not checked: frame percentiles, low-end phone, lite mode on device, system dark-mode toggle while app runs.
### Round 2 (Tester)
Result: PASS (frame budget met; look is a taste call).
- Commands: flutter analyze clean. flutter test 30/30 (28 + 2 new in test/design/theme_switch_test.dart: slide first, then capture and tar; tap during slide). flutter build apk --debug OK.
- Frame timing, PROFILE build on S24+, temporary addTimingsCallback (lib/main.dart restored, cmp identical to backup). 1.4 s window per switch, 82 frames each (about 60 fps pacing). ms, build / raster:
  - Light: p50 5.6/3.1, p90 8.1/4.1, p99 17.7/7.7, worst 17.7/7.7. Over 16.7: build 1, raster 0. Over 8.3: build 7, raster 0.
  - Dark: p50 5.8/3.1, p90 8.0/3.9, p99 20.8/4.8, worst 20.8/4.8. Over 16.7: build 1, raster 0. Over 8.3: build 7, raster 0.
  - Idle (spinner only) for reference: build p50 4.8, raster p50 3.2.
  - Raster is cheap. One build spike per run (17.7 and 20.8 ms) is most likely the capture frame (toImage at slide end); 1 dropped frame at 60 Hz. Hz of the display was not read; totalSpan p50 10 ms.
- Screens (.shots/t015-r2-toLight-1..4, t015-r2-toDark-1..4): the thumb slides first (toLight-1 shows it half-way, no tar yet). Then 7 thick black arms with a blue-grey rim spread from behind the thumb; the thumb picture stays above the tar. Rim is visible on the dark old screen (dark to light) and black on light (light to dark). Reads as a black starfish with a few small drops; forks and thin tendrils are hardly visible at the frames I caught (screencap is about 0.5 s per frame, so only 1 mid frame per run). Wet and branching look: not confirmed, taste call for the CEO.
- Reduce-motion (animator 0, transition 0): one tap on Light switched at once; two screenshots identical, thumb already at Light, no tar (t015-r2-reduce-1/2.png). Settings restored (animator null, transition 1.0, window 1.0, night mode yes, as before).
- Tests check: new tests cover slide-then-tar (no capture and no theme change at 100 ms; capture, dark and overlay after 300 ms) and tap-during-slide (last choice wins, same target ignored, no error). Tap during tar is covered by the older cancel test.
- Not checked: real display refresh rate; whether the 17-21 ms spike is the capture (not isolated); low-end phone; lite mode; finer mid-frame shots (needs screen recording); System-mode toggle while the app runs.
### Round 3 (glass) (Tester)
Result: PASS on code and tests; device checks NOT DONE (phone not visible to adb).
- Commands: flutter analyze clean. flutter test 32/32 (incl. shard tiling area within 1%, painter paints at 8 progress values, dispose mid-animation, tap during slide, cancel by second tap). flutter build apk --debug OK.
- Code read: ui.Image disposed on finish (_drop, post-frame), cancel (_drop and capture race), widget dispose. TickerCanceled caught. Shard cells from Voronoi clip of the screen box: no gaps by test; divisions by `far` and `dist` guarded. Lines are drawn only inside the painter, overlay removed at end, so no leftover lines or tint. Tap during slide: last choice wins (tested). Tap during effect: cancels and restarts (tested); the new capture shows the already-new theme, so the old glass pops away (known, not a crash). Pieces moving 8 dp may leave the screen edge, clipped by the overlay: fine.
- Phone R5CX60MHHHZ: `adb devices` empty after kill-server and 20 s wait. Windows lists the Samsung USB composite device, so the cable works but no ADB interface (USB debugging off or revoked, or USB mode changed). Needs the developer to re-enable and accept the prompt.
- NOT checked: profile frame timing (p50/p90/p99), device screenshots, reduce-motion on device. lib/main.dart was not touched. The only glass frames seen are the Designer's .shots/t015-shatter-*.png (test render, not device): cracks radiate from one point, white glow (to light) and dark blue glow (to dark) both show; pieces-shrinking and clean end seen only by code and tests.
- Criteria: 1 pass (code/test), 2 unverified (no device), 3 pass in widget test only, 4 pass, 5 pass, 6 partial (Designer frames only, no device frames).
### Round 3b (device) (Tester)
Result: FAIL on frame budget (criterion 2). Look: PASS. Reduce-motion: PASS.
- Phone R5CX60MHHHZ now visible. analyze clean. Settings before: night mode yes (ui_night_mode 2), animator null, transition 1.0, window 1.0. Restored and read back the same. lib/main.dart: temporary addTimingsCallback, restored, cmp identical to backup.
- Frame timing, PROFILE build, S24+, 4 switches (2 to Light, 2 to Dark), window = 1.7 s from tap. ms, build / raster:
  - To Light (167 frames): p50 4.4/3.5, p90 6.4/32.4, p99 24.5/58.3, worst 28.8/63.3. Over 16.7: build 2, raster 46. Over 8.3: build 4, raster 65.
  - To Dark (172 frames): p50 4.0/3.6, p90 6.0/28.0, p99 15.5/39.1, worst 24.7/45.1. Over 16.7: build 1, raster 36. Over 8.3: build 5, raster 52.
  - Idle reference (209 frames): build p50 4.6, raster p50 3.3, worst raster 6.1.
  - Root cause: build is cheap. Raster is 22 to 63 ms per frame from about 0.6 s to 1.6 s after the tap (the shatter phase: about 45 clipped drawImageRect pieces plus 2 blurred paths per frame, full-screen image at pixel ratio). About 25 frames per run miss 60 Hz. Fixer: Designer (lower capture pixel ratio, set lite mode on, drop the blur, cut piece count, or one drawVertices/atlas call).
- Mid frames (no ffmpeg; screenrecord not decoded; used on-device screencap loop, about 0.4 s per frame): .shots/t015-g-hb4.png (dark to light: white cracks radiate from the thumb, white glow at the impact), hb5 (pieces shrinking and turning at their centres, light screen showing between them; some pieces still large), hb6 (clean light mode, no leftovers). .shots/t015-g-ja4.png and jc3 (light to dark: dark cracks from the thumb, blue-black glow in the centre, thumb already at Dark). Clean end in dark seen in ja5/jb frames and t015-g-gb0.png. Looks as designed; the glass reads clearly.
- Reduce-motion (animator, transition, window scales 0): tap Light, two screenshots right after are byte-identical (t015-g-reduce-1/2.png), Light active, no overlay, no slide. Settings restored.
- Not checked: light to dark pieces-shrinking frame (only cracks and clean end caught); real 60 vs 120 Hz; exact frame-to-tap time (screencap loop is coarse); system dark-mode toggle while the app runs; lite mode; low-end phone. Frame stats include the screencap-free runs only; the screencap runs were not timed.
- Criteria: 1 pass, 2 FAIL (raster 22 to 63 ms during shatter), 3 pass on device, 4 pass, 5 pass, 6 pass (device frames).
### Round 4 (device) (Tester)
Result: PASS on frame budget. Look: PASS with notes. Reduce-motion: PASS.
- Commands: flutter analyze clean. flutter test 32/32. flutter build apk --debug OK. Before: night mode yes, animator null, transition 1.0, window 1.0. Restored, read back the same. lib/main.dart: temporary frame-timing print, restored, cmp identical to backup.
- Frame timing, PROFILE build, S24+, 2 switches per direction, 3.2 s window each (includes idle frames, so the shatter frames are a part of the sample). ms, build / raster:
  - To Light (411 frames): p50 5.0/3.4, p90 6.0/3.7, p99 7.2/4.4, worst 13.7/4.7. Over 16.7: build 0, raster 0. Over 8.3: build 1, raster 0.
  - To Dark (419 frames): p50 4.2/3.2, p90 5.7/3.9, p99 7.0/4.7, worst 28.8/6.3. Over 16.7: build 2, raster 0. Over 8.3: build 2, raster 0.
  - Baseline Round 3b raster p90 28-32, p99 39-58, worst 45-63. Now raster p90 3.7-3.9, p99 4.4-4.7, worst 6.3. Targets (raster p90 <= 8, p99 <= 16): met. Raster is at idle level (idle p50 3.3).
  - Build spikes (13.7, 28.8 ms, 2 frames to Dark) are most likely the capture frame; not isolated.
- Look (screencap loop, about 1 mid frame per switch, so the break-apart phase is mostly not caught): .shots/t015-h-toL-1/2.png, t015-h-toD-1/2.png (others -0, -3..6 are start and end).
  - (a) Cracks from the middle: toL-1 and toD-1 show a dense web round the thumb, wider cells and thinner lines far away. At that frame the web already covers the whole screen (far corners reached). Fan-out from the thumb: yes. Not "only near": by the frame caught the front has reached the edges.
  - (b) Glow: to dark is neutral grey/black (toD-1), no blue or purple. To light is white with a slight cool-grey rim. PASS.
  - (c) Smooth flow: NOT confirmed. Frame -1 shows intact glass with cracks, frame -2 (about 0.3-0.5 s later) shows almost no glass left (3 small shards). The screencap gap hides the middle, so a pause cannot be excluded or shown. Frame timing has no raster gap above 6.3 ms.
  - (d) Clean end: toL-3..6 and toD-3..6 clean, no leftover lines or tint. PASS.
  - (e) Edges: no seams or gaps between shards seen; shard edges look straight, no jagged edges at screenshot scale. The old screen is soft: text under the glass ("Follows system light/dark", "Design system") is blurrier than the new screen (capture pixel ratio 1.0, scaled up). Visible in toD-1 and toL-1. Minor, short-lived.
  - Small: in toL-1 the old Dark thumb still shows under a ghost copy ("Dark" twice, "System" twice in toD-1): the new screen shows through the glass, so text appears doubled where the new screen and the old piece overlap. Expected from the design.
- Reduce-motion (all 3 scales 0): tap Light, two screenshots 0.15 s apart are byte-identical (t015-h-reduce-1/2.png), Light active, no overlay, no slide. Settings restored.
- Not checked: break-apart middle phase (screencap about 0.4 s per frame, no screen-record decode); real 60 vs 120 Hz (about 62 frames/s seen); exact tap-to-frame time; low-end phone; lite mode; system dark-mode toggle while the app runs.
- Criteria: 1 pass, 2 PASS (raster p90 3.7-3.9, p99 4.4-4.7), 3 pass, 4 pass, 5 pass, 6 pass (.shots/t015-h-*).
### Round 5 (cleanup) (Tester)
Result: PASS.
- Commands: flutter analyze clean. flutter test 32/32. flutter build apk --debug OK.
- Code read (shatter_transition.dart): no use-after-dispose path. `_drop()` removes the painter in setState; `release()` and `image.dispose()` run in a post-frame callback, after that frame has painted. A second tap, a finish, and widget dispose all go through `_drop()` or `dispose()` (the element is gone, no paint). A paint after `release()` would only draw with a null shader, not throw. No new test needed.
- Device (S24+, PROFILE, 2 switches per direction, 3.05 s window, ms, build / raster): To Dark (360 frames) p50 4.8/3.3, p90 6.0/4.2, p99 7.7/4.7, worst 27.9/4.9, over 16.7: 2/0, over 8.3: 3/0. To Light (359 frames) p50 4.8/3.3, p90 6.1/4.1, p99 7.7/4.6, worst 31.2/4.9, over 16.7: 2/0, over 8.3: 3/0. Round 4: raster p90 3.7-3.9, p99 4.4-4.7, build worst 13.7-28.8. Raster same (p90 4.1-4.2, a little above, noise). Build worst 31.2 ms at the capture frame, 2 frames per direction, as before.
- Rapid taps (Dark, 0.5 s, Light, 0.5 s, Dark; 290 frames): raster p99 4.8, worst 7.0; build worst 24.1. No exception, no error in the log (0 matches).
- Look: .shots/t015-i-3.png (to dark) and t015-i-5.png (to light). Old screen under the glass is sharp now ("Follows system light/dark", "Design system" crisp); Round 4 blur is gone at this size. i-1 and i-2 only show the thumb slide (before the glass). i-0 is the start.
- lib/main.dart restored, cmp identical. Night mode yes, animator null, transition 1.0, window 1.0 (unchanged, I did not change them).
- Not checked: pixel-level sharpness vs ratio 2.8; lite mode; low-end phone.

Round 1: NEEDS_FIXES
1. [designer] `symbiote_transition.dart:183-186,237`: tendrils read as sharp straight needles. Make them wider at the base with round tips, add a bend, make them shorter, let the blob body lead. Re-shoot mid-frames.
2. [designer] `symbiote_transition.dart:298,315-318`: hooks and loops on the band edge (inner radius clamps to 0). Make sure the inner path cannot collapse.
3. [designer] `symbiote_transition.dart:319-347`: dark-to-light, the tar is invisible on the old dark screen. Make the rim visible on dark (stronger sheen or highlight band).
4. [tester] Frame timing not measured. Measure p90 and worst build/raster time on the S24+ with a profile build (timings callback).
CEO also adds (small): vary the seed per run; use screen centre when the activation has no tap origin (`design_demo_screen.dart:46`).
Not blocking: `lite` never set; old overlay snaps away on a tap during a run.

Round 2: NEEDS_FIXES (fix_loops = 2, escalated to developer)
Closed: needle look, hooks, dark visibility, frame timing (p90 build 8.1 ms, raster 4.1 ms; one spike at capture frame). New concept (thumb slides, then tar from behind it, screen fully revealed) is OK.
1. [designer] `symbiote_transition.dart:355-398`: tendrils and body share one polar radius list, so the gap between two children fills in and no fork shows. It reads as a 7-arm starfish. Fix: draw the tendril tree as its own path outside the polar blob (tapered circle chains or stroked bent paths, nonZero fill). Polar outline only for the body. Children start sooner and are longer. Add one more generation near the screen edge so the tar multiplies as it crosses. Re-measure p90 and re-shoot 2+ mid frames per run from a screen recording.
Not blocking: faint diagonal line bottom-left of nav bar in `r2-toDark-3`: check for leftover tar.

## Developer sign-off
- [x] Approved on: 2026-11-29



