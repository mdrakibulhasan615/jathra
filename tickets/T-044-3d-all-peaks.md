---
id: T-044
title: 3D models for all peaks
status: BACKLOG
milestone: POST_MVP
complexity: high
tdd: false
ui: true
review: true
designer_codes: false
external: []
depends_on: [T-041]
completed:
fix_loops: 0
---

# T-044 3D models for all peaks

## Goal
Future milestone (developer 2026-12-12: keep 3D, not now). Extend T-041 from 2 bundled peaks to all 3,324 peaks. Do not start without a developer go-ahead.

## Acceptance criteria
- [ ] Batch bake (tool/geo/bake_peak3d.py) -> Supabase storage; on-demand download; 50 MB cache; cloudy peaks use height-colour look.
- [ ] Storage fits free tier (~300 MB of 1 GB, shared with photos; recheck). Bake est. 1-2 days, ~50 GB download (unmeasured).
- [ ] S23 Ultra check, open since T-041: 60 fps drag (Everest ~73k triangles), PSS creep over 10 open/close cycles, Impeller look, TalkBack.
- [ ] Visible "Route approximate" text under the Everest legend (T-041 review recommendation).
- [ ] Before public release: check Everest camp positions against a source (from memory, altitude-checked only).

## Plan (Planner if high, else CEO)
## Design (Designer)
## Build notes (Builder)
## Test report (Tester)
## Review verdict (Reviewer)

## Developer sign-off
- [ ] Approved on:
