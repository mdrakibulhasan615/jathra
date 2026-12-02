---
id: T-021
title: m1-quick-pick-share-backup
status: BACKLOG
milestone: MVP
complexity: normal
tdd: false
ui: true
designer_codes: true
depends_on: [T-020]
completed:
fix_loops: 0
---

# T-021 m1-quick-pick-share-backup

## Goal
Part c of the country logging group (split from T-010 on 2026-12-01). GEO-06 quick pick, GEO-04 shareable map image, D4 guest back-up banner.
Plan (from the T-010 plan): quick pick page on first run (tick many countries fast, alphabetical by continent, "Been" default, skip button, shown once via `quick_pick_done`, never overwrites an existing mark); share image: maplibre 0.4.0 has no snapshot API and a `RepaintBoundary` cannot capture native map views, so draw a Flutter `CustomPaint` card with simplified Natural Earth 50m polygons in the status colours plus the stats text, from a new build-time asset `assets/geo/world_simple.v1.json` (made by `scripts/build_world_simple.mjs`, rounded, about 100-200 KB, deterministic), capture with `RepaintBoundary.toImage`, share with `share_plus` (BSD-3, the one new plugin; approved by the CEO for this ticket, check licence and size when adding); back-up banner: after each status stream event call `shouldPromptBackup(signedIn: false)`; "Not now" calls `dismissBackupPrompt()`; "Back up" is disabled with "Coming soon" until T-011 sign-in. Rule (D19): shows at 10 entries and again after each 10 more.

## Acceptance criteria
- [ ] Quick pick shows once on first run; skip works; ticked countries become Been; existing marks are never overwritten.
- [ ] The share image shows the coloured world and the stats text; the Android share sheet opens.
- [ ] The back-up banner shows at 10 entries, "Not now" hides it, it returns after 10 more; "Back up" is disabled with "Coming soon".
- [ ] Targets 48 dp; status never by colour alone; no overflow at 200% text.

## Plan (Planner)
## Design (Designer)
## Build notes (Builder)
## Test report (Tester)
## Review verdict (Reviewer)

## Developer sign-off
- [ ] Approved on:
