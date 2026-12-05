---
id: T-000
title: <short title>
status: BACKLOG   # BACKLOG|PLANNING|DESIGNING|BUILDING|TESTING|REVIEWING|DEV_CHECKIN|DONE|BLOCKED
milestone: MVP  # MVP|POST_MVP
complexity: normal  # normal|high (high = Reviewer runs)
tdd: false        # true = Tester writes failing tests first
ui: false         # true = Designer runs (only when UI layout or components change)
review: false     # true = Reviewer runs: auth, payments, DB schema, security, or complexity high
designer_codes: false  # true = Designer writes the UI code (CEO sets true for visual tickets)
external: []      # external steps this ticket needs (the developer does them first)
depends_on: []
completed:      # date, set by the CEO on DONE
fix_loops: 0      # +1 per Tester FAIL, Reviewer NEEDS_FIXES, or gate fail. At 2 the CEO stops and asks the developer
---

# T-000 <title>
<!-- On DONE the CEO adds "✅ DONE <date>" here and renames the file to T-NNN-slug.DONE.md -->

## Goal
## Acceptance criteria
- [ ]

## Plan (Planner if high, else CEO)
## Design (Designer)
## Build notes (Builder)
## Test report (Tester)
## Review verdict (Reviewer)
<!-- VERDICT: PASS | NEEDS_FIXES -->
<!-- BLOCKING: ... -->
<!-- CEO_RECOMMENDATION (optional): ... -->

## Developer sign-off
- [ ] Approved on:
