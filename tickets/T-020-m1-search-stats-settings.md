---
id: T-020
title: m1-search-stats-settings
status: BACKLOG
milestone: MVP
complexity: normal
tdd: false
ui: true
designer_codes: true
depends_on: [T-010]
completed:
fix_loops: 0
---

# T-020 m1-search-stats-settings

## Goal
Part b of the country logging group (split from T-010 on 2026-12-01). GEO-01 search, GEO-04 stats, GEO-05 territory switch, settings.
Plan (from the T-010 plan): search page querying the `countries` table (name contains, case-insensitive); picking a result centres the map (`session.focus`) and opens the country sheet; new asset `assets/geo/country_centers.v1.json` ({iso3:[lon,lat,zoom]}) made deterministically by `scripts/build_countries.mjs`; stats tab: `watchStats` stream, countries (been + lived count, wishlist does not), continents, percent of the world (default total 197, D19), territory switch (`include_territories` in meta; Antarctica never counts), `StatsText.build(Stats)` pure Dart; settings tab: theme Light/Dark/System with the existing `ShatterTransition`, territory switch, credits sheet (reuse `areaCredit`), map info, "Delete all my data" (confirm dialog; calls `deleteAll`; T-013 extends it).

## Acceptance criteria
- [ ] Search finds "Mal" and centres the map on the country; the sheet opens.
- [ ] Stats show countries, continents and percent; Lived counts as visited, Wishlist does not; total 197 by default; the territory switch changes the total; Antarctica never counts.
- [ ] Settings: theme switch works; credits sheet opens; delete all asks for confirmation and clears marks, prompt counters and stats; the map repaints.
- [ ] Targets 48 dp; status never by colour alone; no overflow at 200% text.

## Plan (Planner)
## Design (Designer)
## Build notes (Builder)
## Test report (Tester)
## Review verdict (Reviewer)

## Developer sign-off
- [ ] Approved on:
