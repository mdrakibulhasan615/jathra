---
id: T-056
title: City view screen
status: BACKLOG
milestone: MVP
complexity: normal
tdd: false
ui: true
review: false
designer_codes: true
external: []
depends_on: [T-054, T-055]
completed:
fix_loops: 0
---

# T-056 City view screen

## Goal
Country / City switch on the flat maps; mark local areas (CITY-01, 02, 04, 05).

## Acceptance criteria
- [ ] Switch on Simple and Green maps; hidden or disabled with reason on globe.
- [ ] Tap area -> Been / Lived / Wishlist / clear; colour + pattern as countries (NFR-05).
- [ ] Progress per country (areas visited / total).
- [ ] Been/Lived area offers to mark the country; never changes it without confirmation.
- [ ] Clearing a country keeps area marks, after a warning.
- [ ] Loading, offline, unsupported-country states. Credits for new area data shown.

## Plan (Planner if high, else CEO)
Reuse AreaViewController in lib/app/map/maplibre_probe.dart (showAreas, onAreaTap; no screen uses it yet), showGlassSheet.
## Design (Designer)
## Build notes (Builder)
## Test report (Tester)
## Review verdict (Reviewer)

## Developer sign-off
- [ ] Approved on:
