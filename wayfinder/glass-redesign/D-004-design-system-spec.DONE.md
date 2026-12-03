---
id: D-004
title: Glass design system spec
type: prototype
afk: false
status: DONE
blocked_by: [D-001, D-003]
---

## Question
What are the tokens and component rules of the new dark glass design system? The Designer writes the spec and a sample screen in `wayfinder/glass-redesign/proto/system/`: palette (near-black, greys, white text levels), status colours tuned for dark glass with contrast >= 4.5:1, glass levels (from D-001), radius scale with the concentric rule and the large-gap exception, spacing, line widths, Phosphor light icon rules, numeral style, chips, buttons (primary, secondary, destructive), bottom pill, round map buttons with the dashed range ring, sheets, dialogs, motion, and accessibility (48 dp, 200% text, reduce-motion). The developer approves on the phone.

## Answer
DECISION (developer, 2026-12-03): spec `proto/system/SPEC.md` APPROVED with these answers and one change:
- Q16: the live map stays behind Stats and Settings at 50% dim (not plain black).
- Q17: compact chips (icon + count) on the small map card only; full chips elsewhere; TalkBack label always has the word.
- Q18: dialogs put Cancel first with first focus; the red action comes last.
- CHANGE, status fills by zoom (all maps): Wishlist = orange tint fill + orange dots; Lived = green tint fill + green hatch lines. The dots and lines get smaller as the map zooms out; below a zoom threshold the pattern goes away and the country is a solid tint (orange or green). Reason: at world zoom a small country showed only 2-3 dots and did not read as selected. Been stays a solid blue tint. The Designer sets the threshold and tint opacities in the build; icons + legend keep status from being colour only.

Prototype results (Designer, 2026-12-03). Spec: `proto/system/SPEC.md`; code `proto/system/lib/{tokens,glass,components,main}.dart`; app "proto_system" on the S24+. Analyzer clean; `concentricRadius` test passes.
- Status colours: Been #6CC0F0, Lived #3DD6A3, Wishlist/warning #F2A93B, danger #FF7A6B; ≥ 6.5:1 on the worst background (bare land #2A313B). Ink 100/72/55%, numeral tail 40% (large text only, 3.3:1). Glass tint 70% base / 80% raised.
- Radii 8/12/16/24, card 28, sheet 32, full. Nested rule: gap ≤ 6 → outer − gap; 6-24 → half the outer; ≥ 24 or ≥ 2× inner → own radius.
- Components: glass card + ↗ corner button, pill chip (full, compact), primary/secondary/destructive buttons (loading, disabled), plain round map button, zoom capsule, bottom pill (3 tabs, sliding highlight), sheet, dialog, toggle, list row, numeral block, banner, status dot, `TripMarker` (M5, dashed ring). Glass reads its screen position at paint time (works in sliding sheets, scroll, press). Frosted fallback works.
- Raster p90 while panning (60 Hz): map 5.9, map + sheet 6.5, stats 6.6, settings 6.6 ms; UI p90 ≤ 1.9 ms. 120 Hz and heat not tested.
- Shots: `.shots/d004_{map,sheet,stats,stats2,settings,settings2,dialog,map_frosted,map_200,stats_200}-android.png`.
- Note: proto_green took over the phone twice during the run; frame run 2 stopped early (values matched run 1 up to "stats").
- Open for the developer: (1) map stays live and dims 50% behind Stats/Settings, or plain near-black? (2) compact chips (icon + count, no word) on the map card? (3) dialog order: destructive first, Cancel last?
- Not checked: glass over the green map; TalkBack on the phone (labels in code only).
