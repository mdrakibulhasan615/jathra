---
id: T-027
title: m1-status-filters
status: BACKLOG
milestone: MVP
complexity: normal
tdd: true
ui: true
designer_codes: true
external: []
depends_on: [T-023]
completed:
fix_loops: 0
---

# T-027 m1-status-filters

## Goal
Developer request (2026-12-04): filtered views on the map and the share map.
- Map: the status chips in the top-left legend (Been, Lived, Wishlist) are toggles. A tap on a chip hides that status on the map; the chip shows greyed out. Example: tap Been -> the map shows only Lived and Wishlist.
- Share my map: the same chip filter on the share screen. Default: Been and Lived shown, Wishlist hidden.
- The two filters are separate: a change on one does not change the other.
- CEO defaults (developer may change): the map filter resets to "all shown" at each app start (no stored setting); the share filter starts at Been + Lived each time the share screen opens. A hidden status hides its tint, pattern and small-country dot. Hidden countries still open their sheet on tap (like unmarked ones). Stats counts do not change. At least one status may be hidden; hiding all three shows the plain map.

## Acceptance criteria
- [ ] A tap on a legend chip hides and shows that status on the flat map and the globe (tint, pattern, dot); the chip greys out; TalkBack reads the state ("Been, hidden" / "Been, shown"); 48 dp targets.
- [ ] Share my map has the same filter, default Been + Lived; the shared image shows only the selected statuses.
- [ ] The map and share filters are independent.
- [ ] Taps on hidden countries still open the country sheet; Stats unchanged.
- [ ] Unit tests for the filtered expressions/filters; widget tests for the chips.

## Plan (Planner)
## Design (Designer)
## Build notes (Builder)
## Test report (Tester)
## Review verdict (Reviewer)
<!-- VERDICT: PASS | NEEDS_FIXES -->
<!-- BLOCKING: ... -->
<!-- CEO_RECOMMENDATION (optional): ... -->

## Developer sign-off
- [ ] Approved on:
