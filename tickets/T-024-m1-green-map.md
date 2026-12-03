---
id: T-024
title: m1-green-map
status: BACKLOG
milestone: MVP
complexity: normal
tdd: true
ui: true
designer_codes: false
external: []
depends_on: [T-023]
completed:
fix_loops: 0
---

# T-024 m1-green-map

## Goal
The third map look "Green" (D-002, D-005): MapLibre with `color_z6.pmtiles` (variant A Moss, RICH z0-6, ~20.5 MB: NASA Blue Marble NG July + baked Mapterhorn hillshade), dark blue-grey water, thin white borders, status fills by zoom (T-023).
- Move the data tools from the git-ignored prototype `wayfinder/glass-redesign/proto/green-map/tool/` into `scripts/` (deterministic; raw downloads never in git; document the rebuild). Darken Antarctica and Greenland. Fix the brief brightness seam between zooms if it shows in RICH.
- Ship the pmtiles as an asset; on first run copy it to app storage; load with `pmtiles://file:///…` (proven on the S24+).
- Map choice sheet from the map button (T-023): Simple flat / Globe / Green; the choice is saved in settings and restored on start.
- Credits: NASA Earth Observatory, Mapterhorn + Copernicus text, Natural Earth (credits sheet).
- Tilt up to 60° on the green map.

## Acceptance criteria
- [ ] The map choice sheet switches between the three maps; the choice survives an app restart.
- [ ] The green map shows the Moss look with hillshade at world and country zoom; Antarctica and Greenland are not bright.
- [ ] First-run copy works and is safe on a second run and after an app update (no duplicate, no corrupt file).
- [ ] Credits show all sources.
- [ ] Raster p90 ≤ 8 ms while panning and tilted on the S24+; APK size growth recorded.

## Plan (Planner)
## Design (Designer)
## Build notes (Builder)
## Test report (Tester)
## Review verdict (Reviewer)

## Developer sign-off
- [ ] Approved on:
