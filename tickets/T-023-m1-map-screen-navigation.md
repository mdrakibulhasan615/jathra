---
id: T-023
title: m1-map-screen-navigation
status: BACKLOG
milestone: MVP
complexity: high
tdd: false
ui: true
designer_codes: true
external: []
depends_on: [T-022]
completed:
fix_loops: 0
---

# T-023 m1-map-screen-navigation

## Goal
The new shell and map tab in the glass style (map `wayfinder/glass-redesign/MAP.md`, spec `SPEC.md`, D-006).
- Bottom glass pill with 3 tabs (Map, Stats, Settings), sliding highlight from T-022. The live map stays behind Stats and Settings at 50% dim.
- Round glass map buttons on the right: search, map choice (button only; the sheet and green map come in T-024), locate (plain, no dashed ring), zoom capsule.
- Space for the Mapbox logo and attribution above the pill.
- Mapbox globe in `androidHostingMode: TLHC_VD` + `textureView: true` so the glass samples it.
- Status fills by zoom on the flat map and the globe: Been solid blue tint; Lived green tint + hatch; Wishlist orange tint + dots; the pattern shrinks as the map zooms out and becomes a solid tint below a threshold (Designer sets threshold and opacities).
- Thin solid white country borders.
- Back-up banner position above the pill.

## Acceptance criteria
- [ ] The pill switches tabs with the D-006 motion; the map stays live and dimmed behind Stats/Settings.
- [ ] Map buttons work (search opens search, locate, zoom); targets 48 dp; TalkBack labels.
- [ ] Glass samples both the flat map and the globe on the S24+; raster p90 ≤ 8 ms while panning.
- [ ] Status fills follow the zoom rule on both maps; small countries read as marked at world zoom.
- [ ] Mapbox attribution is visible and not under the pill.

## Plan (Planner)
## Design (Designer)
## Build notes (Builder)
## Test report (Tester)
## Review verdict (Reviewer)

## Developer sign-off
- [ ] Approved on:
