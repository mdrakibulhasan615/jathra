---
id: D-006
title: Rollout order and build tickets
type: grilling
afk: false
status: DONE
blocked_by: [D-002, D-004]
---

## Question
In which order do we rebuild the app, and what happens to existing work? Decide: the build tickets (design system, bottom pill + map controls, map choice + green map, each screen restyle, share card), what we delete (light theme, ThemeSwitch, ShatterTransition from T-015, Inter), how T-021 (share card light palette) and T-020 (theme row in settings) change, test and shot updates, and where the tickets sit relative to T-008, T-011-T-014.

## Answer
DECISION (developer, 2026-12-03). Q19-Q23 and Q25: YES. Q24: CHANGED (see Motion).
- Q19 Build tickets (MVP, before T-014): T-022 glass design system foundation (tokens, Outfit, Phosphor Light TTF + own IconData, glass shader + frosted fallback, components, motion; delete light theme, ThemeSwitch, ShatterTransition, Inter) → T-023 map screen and navigation (bottom pill, right map buttons, 50% dim behind tabs, Mapbox attribution space, status fills by zoom on flat + globe, Mapbox TLHC_VD + textureView) → T-024 green map (data scripts into the project, copy to storage on first run, map choice button + sheet, remembered, credits, darker Antarctica/Greenland) and T-025 screen restyle (country sheet, search, stats numerals, settings without theme row, quick pick, banner, dialogs) in parallel → T-026 share card.
- Q20 T-021 approved now; T-025/T-026 restyle its screens. T-008 any time. T-011-T-013 after T-022 and T-025.
- Q21 Share card: dark card, vector world in dark grey, plain status tints (no patterns at card size), Outfit numerals, legend with icons.
- Q22 Delete the old theme code and tests, with a git tag first.
- Q23 Dashed disputed borders: POST_MVP. MVP borders = thin solid white.
- Q25 Checkpoint commit + tag after the T-021 approval, before T-022. Prototype apps and large raw data stay out of git.
- Motion (Q24 changed; developer references, read by the CEO):
  - Reel "19 Principles of UX & Animation": exaggeration, origin awareness, staggering, squash and stretch, rubber banding, Doherty threshold (< 400 ms), anticipation, Fitts's law, slow in / slow out, Hick's law, follow-through, arcs, Von Restorff, timing, interruptible motion, secondary action, solid drawing, frequency of use. Apply them.
  - Tab switch (Map/Stats/Settings): the lighter glass highlight in the pill moves to the new tab with the reel's fade in/out speed, a slight jiggle (squash and stretch + follow-through, small overshoot) and a slight glass distortion while it moves. Interruptible.
  - Glass boxes appearing (reel "Admin Dashboard"): boxes appear staggered (left to right / top to bottom), each fades in with a slight rise and blur-to-sharp; the box comes first, its content fades in just after. About 200-350 ms per box, about 60-100 ms stagger, ease with a small overshoot (the reel code uses back.out(2), 0.35 s; drag ghost scale 1.04, rotation -2°).
  - Reduce-motion: no movement, short fades only.
- Bugs from the developer's test of proto_system (fix in T-022): (1) on the Stats page, the glass edge light flickers while scrolling; (2) at the end of the scroll (overscroll), the background turns black instead of glass. 
- Glass edge (T-022): add a slight colour distortion on the glass edge while the map moves, like the developer's reference image (rainbow fringe along a bent edge = chromatic aberration in the refraction ring). Keep it subtle.
