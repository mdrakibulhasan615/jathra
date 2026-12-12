---
id: T-055
title: Area download and cache
status: BACKLOG
milestone: MVP
complexity: normal
tdd: true
ui: false
review: false
designer_codes: false
external: [ES20]
depends_on: [T-053]
completed:
fix_loops: 0
---

# T-055 Area download + cache

## Goal
App downloads area shapes per country only when needed, then works offline (CITY-06).

## Acceptance criteria
- [ ] Public bucket; files + manifest from T-053; MYS stays bundled (free sample, works offline).
- [ ] Download once, check sha256, cache; new version replaces old.
- [ ] Offline / failed / corrupt download: clear error state, retry, no crash.
- [ ] Unsupported country is a distinct result (not an error).

## Plan (Planner if high, else CEO)
Extend lib/app/map/area_layer.dart `areaAssets`. Check Supabase free egress (5 GB) is enough.
## Design (Designer)
## Build notes (Builder)
## Test report (Tester)
## Review verdict (Reviewer)

## Developer sign-off
- [ ] Approved on:
