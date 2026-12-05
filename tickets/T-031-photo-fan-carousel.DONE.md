---
id: T-031
title: Photo gallery as fanned card carousel
status: DONE   # BACKLOG|PLANNING|DESIGNING|BUILDING|TESTING|REVIEWING|DEV_CHECKIN|DONE|BLOCKED
milestone: POST_MVP  # MVP|POST_MVP
complexity: normal  # normal|high (high = Reviewer runs)
tdd: false        # true = Tester writes failing tests first
ui: true          # true = Designer runs (only when UI layout or components change)
review: false     # true = Reviewer runs: auth, payments, DB schema, security, or complexity high
designer_codes: true  # true = Designer writes the UI code (CEO sets true for visual tickets)
external: []      # external steps this ticket needs (the developer does them first)
depends_on: [T-012]
completed: 2026-12-05      # date, set by the CEO on DONE
fix_loops: 0      # +1 per Tester FAIL, Reviewer NEEDS_FIXES, or gate fail. At 2 the CEO stops and asks the developer
---

✅ DONE 2026-12-05
# T-031 Photo gallery as fanned card carousel
<!-- On DONE the CEO adds "✅ DONE <date>" here and renames the file to T-NNN-slug.DONE.md -->

## Goal
Country sheet photo section (`lib/photos/photo_gallery.dart`, `PhotoGallery`): replace thumb grid with a fanned hand-of-cards carousel. Beta polish. Photo storage/access code unchanged (review: false).

## Acceptance criteria
- [x] Front photo centred, upright, raised; side cards rotated outward + dropped around a bottom-centre pivot, fanned left/right.
- [x] 3 cards visible (centre + 1 each side); deeper fan (2 each side) when width allows.
- [x] Rounded corners, soft shadow. NO text/labels/titles on the cards (images only).
- [x] Horizontal swipe and tap on a side card bring it to centre; eased anim ~0.7 s, curve Cubic(0.22,1,0.36,1); reduce motion = no anim (Motion.of).
- [x] Tap centre card opens full viewer (signed URL); delete via long-press + viewer delete keeps working; confirm dialog unchanged.
- [x] Add ("+") still reachable (outside the fan), busy state, limit/error messages, retry on load fail, signed-out line, loading skeleton, empty state.
- [x] Collapsed (default): deck half visible, clipped in the photo box. Tap a photo -> expanded: deck rises, fans wider, box grows up and overlaps the notes box. Tap outside a photo -> collapse. Expand/collapse ~700 ms ease + small jiggle (settle overshoot); reduce motion = instant. (dev request 2026-12-05)
- [x] Expanded: cards leave the box (no panel, no clip), float on top of everything; box stays in place. Collapsed stays clipped in box. (dev change at DEV_CHECKIN 2026-12-05)
- [x] Cards rise out of the box top; hidden bottom part never shows below the box (bottom clip at box edge during anim; at rest all cards above box bottom). (dev 2026-12-05)
- [x] Semantics: each card a button "Photo i of n"; TalkBack long-press "delete"; off-screen cards excluded.
- [x] Glass gotchas: no Opacity/ImageFiltered above a Glass, no per-item RepaintBoundary.
- [x] `flutter test` + `flutter analyze` clean; device screenshot on R5CW22W65RF.

## Plan (Planner if high, else CEO)
- files: lib/photos/photo_gallery.dart (replace `_grid`/`_Thumb` layout with `_Fan`), test/photos/photo_gallery_flow_test.dart (update finders if needed).
- fan: Stack of Transform(alignment bottomCenter, rotate + translate) per card, driven by one AnimationController value `pos` (double index). Card offset d = i - pos: angle ~ d*12deg, dx ~ d*0.42w, dy ~ |d|*~14dp, z-order by |d|. Card ~3:4 portrait, height ~220dp.
- input: GestureDetector horizontal drag -> pos follows, release snaps (velocity) to nearest int with 700 ms Cubic(0.22,1,0.36,1).
- keep: _load/_add/_delete/_open, thumbs via signedUrls, keys `photo-<id>`, `photo-add`.
- add: "+" AppButton or tile next to PHOTOS header row or below fan.

## Design (Designer)
- files: lib/photos/photo_gallery.dart, lib/design/tokens/glass_tokens.dart (Motion.fan 700ms, fanCurve Cubic(0.22,1,0.36,1), fanJiggle Cubic(0.22,1.5,0.36,1), Shadows.card), test/photos/photo_gallery_flow_test.dart (+2 tests). country_sheet.dart unchanged.
- tree: Transform.translate(-reserve) > TapRegion(onTapOutside collapse) > GestureDetector(bg collapse) > Column[spacer, opaque panel(header PHOTOS·n + round `photo-add`, deck), message].
- card: w=min(168,0.46*inner), 3:4, Corners.lg, Shadows.card, rim, image only. Per step scale -8%, scrim 0.3.
- collapsed: 55% of centre card visible, spread 0.42w, tilt 6deg, drop 10. expanded: spread 0.62w, tilt 10deg, drop 16, panel lift ~180dp over notes. 2 per side if inner>=~585dp.
- known: TalkBack collapse only via outside tap/viewer; any outside tap (incl. sheet drag) collapses.
- Designer: analyze clean, flutter test 577 pass. No device shot: debug APK = INSTALL_FAILED_VERSION_DOWNGRADE (installed versionCode 2001); uninstall refused (would wipe marks).
## Build notes (Builder)
## Test report (Tester)
- PASS. analyze clean; flutter test 577 pass, 57 skip, 0 fail. release arm64 split build installed with -r (versionCode 2001, no uninstall). logcat clean.
- device (Saudi Arabia, 2 photos, read-only): collapsed half-visible deck, tap expands over Notes, tap outside collapses (a11y bounds checked). Shots: .shots/t031-{collapsed,expanded,after-outside}-android.png.
- minor: expanded right side card ~30px past panel right border.
- rework (OverlayPortal, cards float above sheet): PASS. analyze clean, 577 pass. Collapsed clipped in box; expanded over Notes, box fixed; outside tap collapses, not passed to Notes. Shots t031b-*. Minor: expanded right card covers "+" (collapse first). Barrier blocks sheet gestures while expanded.
- rise-out fix (_DeckClip bottom clip): PASS. 577 pass, analyze clean. At rest all cards above box bottom; mid-rise/mid-sink grabs: nothing below box. Shots t031c-*, motion strip t031c-motion-strip.png. No ffmpeg: single grabs only.
- not on device: viewer/delete, swipe, side tap, timing/jiggle, reduce motion, 2-per-side, TalkBack, error states (widget tests only).
## Review verdict (Reviewer)
<!-- VERDICT: PASS | NEEDS_FIXES -->
<!-- BLOCKING: ... -->
<!-- CEO_RECOMMENDATION (optional): ... -->

## Developer sign-off
- [x] Approved on: 2026-12-05
