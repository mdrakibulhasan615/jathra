---
id: T-054
title: "Area marks: sync and server rules"
status: BACKLOG
milestone: MVP
complexity: high
tdd: true
ui: false
review: true
designer_codes: false
external: []
depends_on: []
completed:
fix_loops: 0
---

# T-054 Area marks: sync + server rules

## Goal
Area marks sync like country marks; server enforces the plan (ENT-01, ENT-03, NFR-01, NFR-02).

## Acceptance criteria
- [ ] Table + owner-only RLS; FK cascade on account delete; export keeps area marks.
- [ ] Local AreaMarks (dirty, soft delete) push/pull; offline edits sync, no duplicates, no loss.
- [ ] Free plan: server accepts MYS areas only. Premium (not expired): all. Expired: delete nothing; new non-MYS marks blocked; rows stay readable.
- [ ] A blocked mark never wedges sync of other rows and never vanishes from the phone silently.
- [ ] PGlite tests: owner, stranger, friend, signed-out, free, premium, expired.

## Plan (Planner if high, else CEO)
## Design (Designer)
## Build notes (Builder)
## Test report (Tester)
## Review verdict (Reviewer)

## Developer sign-off
- [ ] Approved on:
